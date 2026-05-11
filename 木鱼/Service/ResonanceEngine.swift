import AVFoundation
import CoreHaptics
import UIKit

final class ResonanceEngine {
    static let shared = ResonanceEngine()

    private var playerPools: [String: [AVAudioPlayer]] = [:]
    private var nextPlayerIndex: [String: Int] = [:]
    private var isPrepared = false

    private init() {}

    func prepare() {
        guard !isPrepared else { return }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            buildPlayerPools()
            isPrepared = true
        } catch {
            isPrepared = false
        }
    }

    func play(_ resonance: Resonance, pack: SoundPack = .clean, intensity: Double) {
        guard resonance != .silent else { return }
        prepare()

        let key = poolKey(resonance: resonance, pack: pack)
        guard isPrepared, let pool = playerPools[key], !pool.isEmpty else { return }

        let poolIndex = nextPlayerIndex[key, default: 0] % pool.count
        let player = pool.first(where: { !$0.isPlaying }) ?? pool[poolIndex]
        nextPlayerIndex[key] = (poolIndex + 1) % pool.count

        player.stop()
        player.currentTime = 0
        player.volume = Float(min(0.92, max(0.18, intensity * pack.volumeMultiplier)))
        if player.enableRate {
            player.rate = Float.random(in: 0.985...1.015)
        }
        player.play()
    }

    private func buildPlayerPools() {
        for pack in SoundPack.allCases {
            Resonance.allCases
                .filter { $0 != .silent }
                .forEach { resonance in
                    playerPools[poolKey(resonance: resonance, pack: pack)] = (0..<6).compactMap { variant in
                        let data = makeWAVData(for: resonance, pack: pack, variant: variant)
                        guard let player = try? AVAudioPlayer(data: data) else { return nil }
                        player.enableRate = true
                        player.prepareToPlay()
                        return player
                    }
                }
        }
    }

    private func poolKey(resonance: Resonance, pack: SoundPack) -> String {
        "\(resonance.rawValue).\(pack.rawValue)"
    }

    private func makeWAVData(for resonance: Resonance, pack: SoundPack, variant: Int) -> Data {
        let sampleRate = 44_100
        let duration = max(0.18, resonance.duration * (pack == .mist ? 1.18 : 1))
        let frameCount = Int(Double(sampleRate) * duration)
        let pitch = (1 + (Double(variant) - 2.5) * 0.012) * pack.pitchMultiplier
        var samples: [Int16] = []
        samples.reserveCapacity(frameCount)

        for frame in 0..<frameCount {
            let time = Double(frame) / Double(sampleRate)
            let release = min(1, max(0, (duration - time) / 0.024))
            let attack = min(1, time / 0.004)
            let envelope = min(attack, release)
            let sample = sampleValue(for: resonance, pack: pack, time: time, pitch: pitch, variant: variant) * envelope
            let clipped = max(-0.92, min(0.92, tanh(sample * 0.74)))
            samples.append(Int16(clipped * Double(Int16.max)))
        }

        return wavData(samples: samples, sampleRate: sampleRate)
    }

    private func sampleValue(for resonance: Resonance, pack: SoundPack, time: Double, pitch: Double, variant: Int) -> Double {
        let texture = smoothTexture(time: time, seed: Double(variant) * 0.37) * pack.noiseMultiplier

        switch resonance {
        case .wood:
            let lowPitch = pack == .deepWood ? 138.0 : 164.0
            let bodyDecay = pack == .deepWood ? 14.0 : 18.0
            let tap = sin(.pi * 2 * 420 * pitch * time) * 0.46 * exp(-76 * time)
            let body = (
                sin(.pi * 2 * lowPitch * pitch * time) * 0.82 +
                sin(.pi * 2 * lowPitch * 1.54 * pitch * time) * 0.32 +
                sin(.pi * 2 * lowPitch * 2.18 * pitch * time) * 0.18
            ) * exp(-bodyDecay * time)
            let hollow = sin(.pi * 2 * 274 * pitch * time) * 0.24 * exp(-28 * time)
            let grain = texture * 0.12 * exp(-96 * time)
            let secondPulseTime = max(0, time - 0.014)
            let mutedRebound = sin(.pi * 2 * 225 * pitch * secondPulseTime) * 0.10 * exp(-54 * secondPulseTime) * (time > 0.014 ? 1 : 0)
            return tap + body + hollow + grain + mutedRebound

        case .bell:
            let attack = min(1, time / 0.01)
            let chime = sin(.pi * 2 * 760 * pitch * time) * exp(-4.8 * time)
            let shimmer = sin(.pi * 2 * 1_430 * pitch * time) * (pack == .crystal ? 0.36 : 0.22) * exp(-6.2 * time)
            let air = sin(.pi * 2 * 2_040 * pitch * time) * (pack == .mist ? 0.10 : 0.07) * exp(-9.0 * time)
            return (chime + shimmer + air) * attack * 0.68

        case .rain:
            let click = texture * 0.18 * exp(-64 * time)
            let drop = sin(.pi * 2 * 470 * pitch * time) * 0.44 * exp(-(pack == .mist ? 12 : 18) * time)
            let low = sin(.pi * 2 * 210 * pitch * time) * (pack == .deepWood ? 0.32 : 0.20) * exp(-13 * time)
            return click + drop + low

        case .silent:
            return 0
        }
    }

    private func smoothTexture(time: Double, seed: Double) -> Double {
        let a = sin(.pi * 2 * 820 * time + seed) * 0.46
        let b = sin(.pi * 2 * 1_270 * time + seed * 1.7) * 0.28
        let c = sin(.pi * 2 * 310 * time + seed * 2.3) * 0.18
        return a + b + c
    }

    private func wavData(samples: [Int16], sampleRate: Int) -> Data {
        let bitsPerSample = 16
        let channelCount = 1
        let byteRate = sampleRate * channelCount * bitsPerSample / 8
        let blockAlign = channelCount * bitsPerSample / 8
        let dataSize = samples.count * MemoryLayout<Int16>.size

        var data = Data()
        appendString("RIFF", to: &data)
        appendUInt32(UInt32(36 + dataSize), to: &data)
        appendString("WAVE", to: &data)
        appendString("fmt ", to: &data)
        appendUInt32(16, to: &data)
        appendUInt16(1, to: &data)
        appendUInt16(UInt16(channelCount), to: &data)
        appendUInt32(UInt32(sampleRate), to: &data)
        appendUInt32(UInt32(byteRate), to: &data)
        appendUInt16(UInt16(blockAlign), to: &data)
        appendUInt16(UInt16(bitsPerSample), to: &data)
        appendString("data", to: &data)
        appendUInt32(UInt32(dataSize), to: &data)

        samples.forEach { sample in
            appendInt16(sample, to: &data)
        }

        return data
    }

    private func appendString(_ string: String, to data: inout Data) {
        data.append(string.data(using: .ascii) ?? Data())
    }

    private func appendUInt16(_ value: UInt16, to data: inout Data) {
        var littleEndian = value.littleEndian
        withUnsafeBytes(of: &littleEndian) { data.append(contentsOf: $0) }
    }

    private func appendUInt32(_ value: UInt32, to data: inout Data) {
        var littleEndian = value.littleEndian
        withUnsafeBytes(of: &littleEndian) { data.append(contentsOf: $0) }
    }

    private func appendInt16(_ value: Int16, to data: inout Data) {
        var littleEndian = value.littleEndian
        withUnsafeBytes(of: &littleEndian) { data.append(contentsOf: $0) }
    }
}

final class HapticEngine {
    static let shared = HapticEngine()

    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let selectionGenerator = UISelectionFeedbackGenerator()
    private var coreHapticsEngine: CHHapticEngine?

    private init() {
        setupCoreHaptics()
    }

    func prepare() {
        rigidImpact.prepare()
        lightImpact.prepare()
        softImpact.prepare()
        selectionGenerator.prepare()
        try? coreHapticsEngine?.start()
    }

    func strike(resonance: Resonance, intensity: CGFloat) {
        let power = min(1, max(0.42, intensity))

        if playPattern(for: resonance, intensity: Float(power)) {
            return
        }

        switch resonance {
        case .wood:
            rigidImpact.impactOccurred(intensity: min(1, power * 0.92))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.038) { [lightImpact] in
                lightImpact.impactOccurred(intensity: 0.22)
                lightImpact.prepare()
            }
        case .bell:
            lightImpact.impactOccurred(intensity: min(0.72, power * 0.62))
        case .rain:
            softImpact.impactOccurred(intensity: min(0.58, power * 0.46))
        case .silent:
            softImpact.impactOccurred(intensity: 0.20)
        }

        rigidImpact.prepare()
        lightImpact.prepare()
        softImpact.prepare()
    }

    func selection() {
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    private func setupCoreHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        coreHapticsEngine = try? CHHapticEngine()
        coreHapticsEngine?.stoppedHandler = { [weak self] _ in
            try? self?.coreHapticsEngine?.start()
        }
        coreHapticsEngine?.resetHandler = { [weak self] in
            try? self?.coreHapticsEngine?.start()
        }
        try? coreHapticsEngine?.start()
    }

    private func playPattern(for resonance: Resonance, intensity: Float) -> Bool {
        guard let coreHapticsEngine else { return false }

        let events: [CHHapticEvent]

        switch resonance {
        case .wood:
            events = [
                transient(intensity: intensity * 0.86, sharpness: 0.78, time: 0),
                transient(intensity: intensity * 0.18, sharpness: 0.18, time: 0.042)
            ]
        case .bell:
            events = [
                transient(intensity: intensity * 0.48, sharpness: 0.95, time: 0),
                transient(intensity: intensity * 0.14, sharpness: 0.74, time: 0.058)
            ]
        case .rain:
            events = [
                transient(intensity: intensity * 0.30, sharpness: 0.34, time: 0),
                transient(intensity: intensity * 0.10, sharpness: 0.18, time: 0.036)
            ]
        case .silent:
            events = [
                transient(intensity: 0.14, sharpness: 0.08, time: 0)
            ]
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try coreHapticsEngine.makePlayer(with: pattern)
            try player.start(atTime: 0)
            return true
        } catch {
            return false
        }
    }

    private func transient(intensity: Float, sharpness: Float, time: TimeInterval) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: time
        )
    }
}
