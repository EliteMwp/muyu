import Darwin
import SwiftUI

struct ContentView: View {
    @AppStorage("muyu.equippedSkin") private var equippedSkin = InstrumentSkin.classic.rawValue
    @State private var selectedPage: RootPage = .tap

    private var skin: InstrumentSkin {
        InstrumentSkin(rawValue: equippedSkin) ?? .classic
    }

    var body: some View {
        ZStack {
            BrightAppBackground(tint: skin.glow)

            VStack(spacing: 0) {
                TabView(selection: $selectedPage) {
                    MuyuGameView()
                        .tag(RootPage.tap)

                    RewardsView()
                        .tag(RootPage.rewards)
                }
                .muyuPageStyle()

                PageSwitchBar(selection: $selectedPage, tint: skin.glow)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
            }
        }
        .tint(skin.glow)
        .preferredColorScheme(.light)
    }
}

private enum RootPage: String, CaseIterable, Hashable, Identifiable {
    case tap
    case rewards

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tap:
            return "静心敲击"
        case .rewards:
            return "奖励系统"
        }
    }

    var icon: String {
        switch self {
        case .tap:
            return "hand.tap.fill"
        case .rewards:
            return "gift.fill"
        }
    }
}

private struct BrightAppBackground: View {
    let tint: Color

    var body: some View {
        LightSceneBackground(tint: tint)
    }
}

private struct LightSceneBackground: View {
    let tint: Color

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.97, blue: 0.90),
                    Color(red: 0.95, green: 0.99, blue: 0.96),
                    Color(red: 0.92, green: 0.96, blue: 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                Rectangle()
                    .fill(tint.opacity(0.22))
                    .frame(height: 190)
                    .blur(radius: 62)
                    .offset(y: -104)

                Spacer()

                Rectangle()
                    .fill(Color(red: 1.0, green: 0.78, blue: 0.46).opacity(0.24))
                    .frame(height: 180)
                    .blur(radius: 66)
                    .offset(y: 78)
            }
        }
        .ignoresSafeArea()
    }
}

private struct PageSwitchBar: View {
    @Binding var selection: RootPage
    let tint: Color

    var body: some View {
        HStack(spacing: 8) {
            ForEach(RootPage.allCases) { page in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        selection = page
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: page.icon)
                            .font(.system(size: 14, weight: .black))
                        Text(page.title)
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .lineLimit(1)
                    }
                    .foregroundStyle(selection == page ? Color.white : Color(red: 0.35, green: 0.25, blue: 0.18).opacity(0.66))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(selection == page ? tint : Color.white.opacity(0.72))
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: Color(red: 0.35, green: 0.20, blue: 0.10).opacity(0.12), radius: 18, x: 0, y: 8)
    }
}

private extension View {
    @ViewBuilder
    func muyuPageStyle() -> some View {
        #if os(iOS)
        self.tabViewStyle(.page(indexDisplayMode: .never))
        #else
        self
        #endif
    }
}

private struct MuyuGameView: View {
    private let soundEngine = ResonanceEngine.shared

    @AppStorage("muyu.totalHits") private var totalHits = 0
    @AppStorage("muyu.todayHits") private var todayHits = 0
    @AppStorage("muyu.bestCombo") private var bestCombo = 0
    @AppStorage("muyu.lastDayKey") private var lastDayKey = ""
    @AppStorage("muyu.selectedResonance") private var selectedResonance = Resonance.wood.rawValue
    @AppStorage("muyu.soundEnabled") private var soundEnabled = true
    @AppStorage("muyu.hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("muyu.breathingEnabled") private var breathingEnabled = true
    @AppStorage("muyu.equippedSkin") private var equippedSkin = InstrumentSkin.classic.rawValue
    @AppStorage("muyu.equippedSoundPack") private var equippedSoundPack = SoundPack.clean.rawValue
    @AppStorage("muyu.unlockedRewards") private var unlockedRewards = ""

    @State private var combo = 0
    @State private var lastTapAt = Date.distantPast
    @State private var tapScale: CGFloat = 1
    @State private var tapSquash: CGFloat = 1
    @State private var hitFlash = false
    @State private var strikeStart = Date.distantPast
    @State private var strikeSerial = 0
    @State private var particles: [TapParticle] = []
    @State private var showResetConfirm = false

    private var resonance: Resonance {
        Resonance(rawValue: selectedResonance) ?? .wood
    }

    private var skin: InstrumentSkin {
        InstrumentSkin(rawValue: equippedSkin) ?? .classic
    }

    private var soundPack: SoundPack {
        SoundPack(rawValue: equippedSoundPack) ?? .clean
    }

    private var unlockedRewardIDs: Set<String> {
        Set(unlockedRewards.split(separator: ",").map(String.init))
    }

    private var accent: Color {
        skin.accent(for: resonance)
    }

    private var titleText: String {
        if combo >= 24 { return "心念如水" }
        if combo >= 12 { return "节奏稳了" }
        if todayHits == 0 { return "空山木鱼" }
        return "烦恼 -1"
    }

    private var subtitleText: String {
        if todayHits == 0 { return "轻敲一下，把今天放慢" }
        if combo > 1 { return "连击 \(combo)" }
        return "今日功德 \(todayHits)"
    }

    var body: some View {
        ZStack {
            CalmBackground(tint: skin.glow)

            GeometryReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: proxy.size.height < 720 ? 16 : 24) {
                        header
                        metricsRow
                        Spacer(minLength: 4)
                        resonancePicker
                        themeSwitcher
                        tapStage
                        mantraPanel
                        Spacer(minLength: 2)
                        controlBar
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 18)
                    .padding(.bottom, 96)
                    .frame(minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .onAppear {
            syncDailyCounter()
            soundEngine.prepare()
            HapticEngine.shared.prepare()
        }
        .confirmationDialog("重新开始", isPresented: $showResetConfirm) {
            Button("清空计数", role: .destructive) {
                resetStats()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("今日、总计和最佳连击都会归零。")
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text(titleText)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.23, green: 0.16, blue: 0.11))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(subtitleText)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.72))
                    .contentTransition(.numericText())
            }

            Spacer()

            Button {
                showResetConfirm = true
                selectionFeedback()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 18, weight: .bold))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(Color(red: 0.35, green: 0.25, blue: 0.18))
                    .background(.white.opacity(0.76), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.black.opacity(0.07), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("重置计数")
        }
    }

    private var metricsRow: some View {
        HStack(spacing: 10) {
            MetricTile(title: "今日", value: "\(todayHits)", icon: "sun.max.fill", tint: skin.accent(for: .bell))
            MetricTile(title: "总计", value: "\(totalHits)", icon: "sparkles", tint: skin.glow)
            MetricTile(title: "最佳", value: "\(bestCombo)", icon: "flame.fill", tint: Color(red: 1, green: 0.45, blue: 0.38))
        }
    }

    private var resonancePicker: some View {
        HStack(spacing: 8) {
            ForEach(Resonance.allCases) { mode in
                ResonanceButton(
                    resonance: mode,
                    isSelected: mode == resonance
                ) {
                    selectResonance(mode)
                }
            }
        }
        .padding(6)
        .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: Color(red: 0.36, green: 0.24, blue: 0.14).opacity(0.08), radius: 16, x: 0, y: 8)
    }

    private var tapStage: some View {
        ZStack {
            BreathingHalo(
                tint: accent,
                isActive: breathingEnabled
            )

            TapImpactLayer(resonance: resonance, skin: skin, start: strikeStart)
                .frame(width: 306, height: 306)
                .allowsHitTesting(false)

            ForEach(particles) { particle in
                TapParticleView(particle: particle)
            }

            Button {
                strike()
            } label: {
                ResonanceInstrumentView(resonance: resonance, skin: skin, isLit: hitFlash)
                    .frame(width: 246, height: 246)
                    .scaleEffect(x: tapScale, y: tapSquash)
                    .rotationEffect(.degrees(hitFlash ? -1.8 : 0))
                    .shadow(color: accent.opacity(0.30), radius: 26, x: 0, y: 18)
                    .id(resonance.id)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.86).combined(with: .opacity),
                        removal: .scale(scale: 1.08).combined(with: .opacity)
                    ))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("敲击")
            .animation(.spring(response: 0.36, dampingFraction: 0.72), value: resonance)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 306)
        .clipped()
    }

    private var mantraPanel: some View {
        VStack(spacing: 8) {
            Text(currentMantra)
                .font(.system(size: 25, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.78)

            Text(progressText)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(accent.opacity(0.88))
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .padding(.horizontal, 18)
        .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    private var controlBar: some View {
        HStack(spacing: 10) {
            ControlToggle(title: "声音", icon: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill", isOn: soundEnabled) {
                soundEnabled.toggle()
                selectionFeedback()
            }

            ControlToggle(title: "触感", icon: hapticsEnabled ? "hand.tap.fill" : "hand.raised.slash.fill", isOn: hapticsEnabled) {
                let willEnable = !hapticsEnabled
                hapticsEnabled.toggle()
                if willEnable {
                    HapticEngine.shared.selection()
                }
            }

            ControlToggle(title: "呼吸", icon: breathingEnabled ? "wind" : "pause.fill", isOn: breathingEnabled) {
                breathingEnabled.toggle()
                selectionFeedback()
            }
        }
    }

    private var currentMantra: String {
        let mantras = [
            "念起即觉",
            "一敲一静",
            "心安在此刻",
            "慢慢来，也很好",
            "万事轻一点"
        ]

        guard todayHits > 0 else { return "准备好了吗" }
        return mantras[totalHits % mantras.count]
    }

    private var progressText: String {
        let remainder = todayHits % 108
        if todayHits > 0 && remainder == 0 {
            return "已完成 \(todayHits / 108) 轮 108"
        }
        let left = 108 - remainder
        return "距离下一轮还差 \(left)"
    }

    private func strike() {
        syncDailyCounter()

        let now = Date()
        if now.timeIntervalSince(lastTapAt) < 0.86 {
            combo += 1
        } else {
            combo = 1
        }
        lastTapAt = now

        todayHits += 1
        totalHits += 1
        bestCombo = max(bestCombo, combo)

        let intensity = min(1, 0.76 + Double(combo) * 0.018)

        if soundEnabled {
            soundEngine.play(resonance, pack: soundPack, intensity: intensity)
        }

        if hapticsEnabled {
            HapticEngine.shared.strike(resonance: resonance, intensity: CGFloat(intensity))
        }

        addParticle()

        strikeSerial += 1
        let currentStrike = strikeSerial
        strikeStart = Date()

        withAnimation(.interactiveSpring(response: 0.08, dampingFraction: 0.62)) {
            tapScale = 0.92
            tapSquash = 0.88
            hitFlash = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.065) {
            guard strikeSerial == currentStrike else { return }

            withAnimation(.spring(response: 0.18, dampingFraction: 0.42)) {
                tapScale = 1.08
                tapSquash = 1.06
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            guard strikeSerial == currentStrike else { return }

            withAnimation(.spring(response: 0.24, dampingFraction: 0.72)) {
                tapScale = 1
                tapSquash = 1
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
            guard strikeSerial == currentStrike else { return }

            withAnimation(.easeOut(duration: 0.16)) {
                hitFlash = false
            }
        }
    }

    private func selectResonance(_ mode: Resonance) {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.74)) {
            selectedResonance = mode.rawValue
            strikeStart = .distantPast
            tapScale = 1
            tapSquash = 1
            hitFlash = false
        }

        selectionFeedback()

        if soundEnabled {
            soundEngine.play(mode, pack: soundPack, intensity: 0.72)
        }
    }

    private var themeSwitcher: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(skin.glow)

                Text("主题")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))

                Spacer()

                Text(skin.title)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(skin.glow)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(skin.glow.opacity(0.13), in: Capsule())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(InstrumentSkin.allCases) { option in
                        ThemeChip(
                            skin: option,
                            isSelected: option == skin,
                            isUnlocked: isSkinUnlocked(option)
                        ) {
                            selectSkin(option)
                        }
                    }
                }
                .padding(.vertical, 1)
            }
        }
        .padding(12)
        .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: skin.glow.opacity(0.08), radius: 14, x: 0, y: 7)
    }

    private func isSkinUnlocked(_ option: InstrumentSkin) -> Bool {
        option == .classic || unlockedRewardIDs.contains("skin.\(option.rawValue)")
    }

    private func selectSkin(_ option: InstrumentSkin) {
        guard isSkinUnlocked(option) else {
            selectionFeedback()
            return
        }

        withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) {
            equippedSkin = option.rawValue
            strikeStart = .distantPast
            hitFlash = false
            tapScale = 1
            tapSquash = 1
        }

        selectionFeedback()
    }

    private func addParticle() {
        let particle = TapParticle(
            text: resonance.particleSymbol,
            color: accent,
            x: CGFloat.random(in: -88...88),
            y: CGFloat.random(in: -138...(-76)),
            rotation: Double.random(in: -12...12)
        )
        let particleID = particle.id

        particles.append(particle)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.82) {
            particles.removeAll { $0.id == particleID }
        }
    }

    private func syncDailyCounter() {
        let key = currentDayKey()
        guard lastDayKey != key else { return }
        lastDayKey = key
        todayHits = 0
        combo = 0
    }

    private func currentDayKey() -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
    }

    private func resetStats() {
        totalHits = 0
        todayHits = 0
        bestCombo = 0
        combo = 0
        lastTapAt = .distantPast
        particles.removeAll()
        selectionFeedback()
    }

    private func selectionFeedback() {
        guard hapticsEnabled else { return }
        HapticEngine.shared.selection()
    }
}

private struct StrikeWave: Identifiable {
    let id = UUID()
    let resonance: Resonance
    let color: Color
    let birthDate = Date()
}

private struct CalmBackground: View {
    let tint: Color

    var body: some View {
        LightSceneBackground(tint: tint)
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .contentTransition(.numericText())

                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.62))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: tint.opacity(0.10), radius: 12, x: 0, y: 7)
    }
}

private struct ResonanceButton: View {
    let resonance: Resonance
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: resonance.icon)
                    .font(.system(size: 16, weight: .bold))
                Text(resonance.title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isSelected ? Color.white : Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.72))
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? resonance.tint : .white.opacity(0.62))
            )
        }
        .buttonStyle(.plain)
    }
}

private struct ThemeChip: View {
    let skin: InstrumentSkin
    let isSelected: Bool
    let isUnlocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: isUnlocked ? skin.icon : "lock.fill")
                    .font(.system(size: 12, weight: .black))

                Text(skin.title)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
            }
            .foregroundStyle(foreground)
            .frame(width: 82, height: 38)
            .background(background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(stroke, lineWidth: 1)
            )
            .opacity(isUnlocked ? 1 : 0.58)
        }
        .buttonStyle(.plain)
    }

    private var foreground: Color {
        if isSelected { return .white }
        if isUnlocked { return Color(red: 0.35, green: 0.25, blue: 0.18).opacity(0.76) }
        return Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.70)
    }

    private var background: Color {
        if isSelected { return skin.glow }
        if isUnlocked { return skin.glow.opacity(0.14) }
        return Color.black.opacity(0.05)
    }

    private var stroke: Color {
        isSelected ? skin.glow.opacity(0.32) : Color.black.opacity(0.06)
    }
}

private struct BreathingHalo: View {
    let tint: Color
    let isActive: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            let cycle = 5.4
            let phase = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle) / cycle
            let breath = 0.5 - Darwin.cos(phase * .pi * 2) * 0.5

            ZStack {
                ForEach(0..<3) { index in
                    let wave = (phase + Double(index) / 3).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(tint.opacity(isActive ? max(0, 0.28 - wave * 0.25) : 0.08), lineWidth: max(1, 14 - wave * 10))
                        .frame(width: 210 + wave * 128, height: 210 + wave * 128)
                        .blur(radius: wave * 1.6)
                }

                Circle()
                    .stroke(tint.opacity(isActive ? 0.46 : 0.16), lineWidth: 2)
                    .frame(width: 282, height: 282)
                    .scaleEffect(isActive ? 0.94 + breath * 0.11 : 0.98)

                Circle()
                    .fill(tint.opacity(isActive ? 0.08 + breath * 0.06 : 0.04))
                    .frame(width: 224, height: 224)
                    .blur(radius: 18)
            }
        }
        .opacity(isActive ? 1 : 0.34)
    }
}

private struct ResonanceInstrumentView: View {
    let resonance: Resonance
    let skin: InstrumentSkin
    let isLit: Bool

    private var tint: Color {
        skin.accent(for: resonance)
    }

    var body: some View {
        ZStack {
            switch resonance {
            case .wood:
                WoodenFishView(tint: tint, skin: skin, isLit: isLit)
            case .bell:
                BellInstrumentView(tint: tint, skin: skin, isLit: isLit)
            case .rain:
                RainInstrumentView(tint: tint, skin: skin, isLit: isLit)
            case .silent:
                SilentInstrumentView(tint: tint, skin: skin, isLit: isLit)
            }
        }
    }
}

private struct WoodenFishView: View {
    let tint: Color
    let skin: InstrumentSkin
    let isLit: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 62, style: .continuous)
                .fill(woodGradient)
                .overlay(woodGrain)
                .overlay(
                    RoundedRectangle(cornerRadius: 62, style: .continuous)
                        .fill(tint.opacity(isLit ? 0.18 : 0))
                        .blendMode(.screen)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 62, style: .continuous)
                        .stroke(.white.opacity(0.16), lineWidth: 2)
                )

            Circle()
                .fill(Color(red: 0.40, green: 0.22, blue: 0.12).opacity(0.34))
                .frame(width: 74, height: 74)
                .overlay(
                    Circle()
                        .stroke(tint.opacity(isLit ? 0.95 : 0.65), lineWidth: isLit ? 6 : 3)
                )
                .scaleEffect(isLit ? 1.08 : 1)

            Text("木")
                .font(.system(size: 48, weight: .black, design: .rounded))
                .foregroundStyle(.white.opacity(isLit ? 0.92 : 0.74))
                .shadow(color: Color(red: 0.36, green: 0.20, blue: 0.10).opacity(0.28), radius: 8, x: 0, y: 4)
        }
        .padding(16)
        .background(
            Circle()
                .fill(tint.opacity(0.16))
                .blur(radius: 10)
                .offset(y: 22)
        )
    }

    private var woodGrain: some View {
        ZStack {
            ForEach(0..<9) { index in
                Capsule()
                    .fill(.white.opacity(index.isMultiple(of: 2) ? 0.09 : 0.05))
                    .frame(width: CGFloat(92 + index * 14), height: 4)
                    .rotationEffect(.degrees(Double(index - 4) * 5))
                    .offset(x: CGFloat(index - 4) * 5, y: CGFloat(index - 4) * 16)
                    .blendMode(.screen)
            }

            RoundedRectangle(cornerRadius: 62, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.36, green: 0.20, blue: 0.10).opacity(0.12),
                            .clear,
                            .white.opacity(0.08)
                        ],
                        startPoint: .bottomTrailing,
                        endPoint: .topLeading
                    )
                )
        }
        .clipShape(RoundedRectangle(cornerRadius: 62, style: .continuous))
    }

    private var woodGradient: LinearGradient {
        switch skin {
        case .classic:
            return LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.70, blue: 0.34),
                    Color(red: 0.84, green: 0.44, blue: 0.20),
                    Color(red: 0.56, green: 0.28, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunset:
            return LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.70, blue: 0.30),
                    Color(red: 1.0, green: 0.44, blue: 0.24),
                    Color(red: 0.68, green: 0.22, blue: 0.13)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .jade:
            return LinearGradient(
                colors: [
                    Color(red: 0.74, green: 0.95, blue: 0.78),
                    Color(red: 0.38, green: 0.76, blue: 0.56),
                    Color(red: 0.18, green: 0.46, blue: 0.34)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .nebula:
            return LinearGradient(
                colors: [
                    Color(red: 0.90, green: 0.91, blue: 1.0),
                    Color(red: 0.66, green: 0.74, blue: 1.0),
                    Color(red: 0.44, green: 0.54, blue: 0.88)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

private struct BellInstrumentView: View {
    let tint: Color
    let skin: InstrumentSkin
    let isLit: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.88, blue: 0.42),
                            Color(red: 0.84, green: 0.52, blue: 0.16),
                            Color(red: 0.68, green: 0.40, blue: 0.14)
                        ],
                        center: .topLeading,
                        startRadius: 16,
                        endRadius: 150
                    )
                )
                .overlay(Circle().stroke(.white.opacity(isLit ? 0.36 : 0.18), lineWidth: isLit ? 5 : 2))

            Circle()
                .fill(Color(red: 0.54, green: 0.31, blue: 0.12).opacity(0.18))
                .frame(width: 122, height: 122)
                .offset(y: 18)
                .overlay(
                    Circle()
                        .stroke(tint.opacity(isLit ? 0.92 : 0.52), lineWidth: isLit ? 8 : 4)
                        .frame(width: 122, height: 122)
                        .offset(y: 18)
                )

            ForEach(0..<4) { index in
                Circle()
                    .stroke(.white.opacity(0.08), lineWidth: 3)
                    .frame(width: CGFloat(118 + index * 28), height: CGFloat(118 + index * 28))
                    .offset(y: 18)
            }

            Image(systemName: "bell.fill")
                .font(.system(size: 54, weight: .black))
                .foregroundStyle(Color(red: 0.56, green: 0.32, blue: 0.10).opacity(0.38))
                .offset(y: -20)
        }
        .padding(22)
        .scaleEffect(isLit ? 1.04 : 1)
        .background(
            Circle()
                .fill(tint.opacity(isLit ? 0.24 : 0.10))
                .blur(radius: 24)
        )
    }
}

private struct RainInstrumentView: View {
    let tint: Color
    let skin: InstrumentSkin
    let isLit: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 64, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.74, green: 0.92, blue: 0.98),
                            Color(red: 0.40, green: 0.78, blue: 0.90),
                            Color(red: 0.20, green: 0.54, blue: 0.70)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 64, style: .continuous)
                        .stroke(.white.opacity(isLit ? 0.34 : 0.16), lineWidth: isLit ? 5 : 2)
                )

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isLit ? 0.48 : 0.26),
                            tint.opacity(isLit ? 0.62 : 0.36),
                            tint.opacity(0.16)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 142, height: 94)
                .offset(y: 12)

            ForEach(0..<5) { index in
                Capsule()
                    .fill(.white.opacity(index.isMultiple(of: 2) ? 0.26 : 0.14))
                    .frame(width: 9, height: CGFloat(24 + index * 4))
                    .offset(x: CGFloat(index - 2) * 29, y: CGFloat(-70 + index * 8))
                    .rotationEffect(.degrees(Double(index - 2) * 9))
            }

            Image(systemName: "drop.fill")
                .font(.system(size: 52, weight: .black))
                .foregroundStyle(.white.opacity(isLit ? 0.72 : 0.46))
                .offset(y: 28)
        }
        .padding(18)
        .background(
            Circle()
                .fill(tint.opacity(isLit ? 0.24 : 0.10))
                .blur(radius: 24)
        )
    }
}

private struct SilentInstrumentView: View {
    let tint: Color
    let skin: InstrumentSkin
    let isLit: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 74, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.94, green: 0.95, blue: 1.0),
                            Color(red: 0.78, green: 0.82, blue: 0.92),
                            Color(red: 0.60, green: 0.65, blue: 0.80)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 74, style: .continuous)
                        .stroke(tint.opacity(isLit ? 0.66 : 0.28), lineWidth: isLit ? 5 : 2)
                )

            Circle()
                .stroke(.white.opacity(isLit ? 0.30 : 0.12), lineWidth: 16)
                .frame(width: 148, height: 148)
                .blur(radius: 0.3)

            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 58, weight: .heavy))
                .foregroundStyle(tint.opacity(isLit ? 0.86 : 0.56))

            ForEach(0..<3) { index in
                Capsule()
                    .fill(.white.opacity(0.10))
                    .frame(width: CGFloat(96 + index * 34), height: 5)
                    .offset(y: CGFloat(58 + index * 17))
            }
        }
        .padding(18)
        .background(
            Circle()
                .fill(tint.opacity(isLit ? 0.18 : 0.08))
                .blur(radius: 24)
        )
    }
}

private struct TapImpactLayer: View {
    let resonance: Resonance
    let skin: InstrumentSkin
    let start: Date

    private var palette: ImpactPalette {
        ImpactPalette(resonance: resonance, skin: skin)
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let age = timeline.date.timeIntervalSince(start)
            let progress = min(max(age / 0.62, 0), 1)

            Canvas { context, size in
                guard age >= 0, age < 0.72 else { return }

                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                drawFlash(context: &context, center: center, progress: progress)
                drawRings(context: &context, center: center, progress: progress)
                drawRays(context: &context, center: center, progress: progress)
                drawBits(context: &context, center: center, progress: progress)
            }
            .blendMode(.normal)
            .opacity(0.96 - progress * 0.28)
        }
    }

    private func drawFlash(context: inout GraphicsContext, center: CGPoint, progress: Double) {
        let radius = CGFloat(58 + progress * 24)
        let opacity = max(0, 0.28 - progress * 0.26)
        let path = Path(ellipseIn: CGRect(x: center.x - radius / 2, y: center.y - radius / 2, width: radius, height: radius))
        context.fill(path, with: .color(palette.glow.opacity(opacity)))
    }

    private func drawRings(context: inout GraphicsContext, center: CGPoint, progress: Double) {
        for index in 0..<3 {
            let offset = Double(index) * 0.13
            let local = min(1, max(0, progress - offset) / (1 - offset))
            let width = CGFloat(max(1.2, 9 - local * 7))
            let radius = CGFloat(92 + local * 180 + Double(index) * 14)
            let verticalScale: CGFloat = resonance == .rain || resonance == .wood ? 0.62 : 1
            let rect = CGRect(x: center.x - radius / 2, y: center.y - radius * verticalScale / 2, width: radius, height: radius * verticalScale)
            let ringColor = index.isMultiple(of: 2) ? palette.ring : palette.secondary

            context.stroke(
                Path(ellipseIn: rect),
                with: .color(ringColor.opacity(max(0, 0.54 - local * 0.54))),
                style: StrokeStyle(lineWidth: width, lineCap: .round)
            )
        }
    }

    private func drawRays(context: inout GraphicsContext, center: CGPoint, progress: Double) {
        let count = resonance == .bell ? 14 : 10

        for index in 0..<count {
            let angle = Double(index) / Double(count) * .pi * 2 + Double(index % 2) * 0.08
            let delay = Double(index % 4) * 0.025
            let local = min(1, max(0, progress - delay) / 0.72)
            let startRadius = CGFloat(42 + local * 18)
            let endRadius = CGFloat(88 + local * 112 + Double(index % 3) * 7)
            let squash: CGFloat = resonance == .rain ? 0.74 : 1
            var path = Path()
            path.move(to: CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * startRadius, y: center.y + CGFloat(Darwin.sin(angle)) * startRadius * squash))
            path.addLine(to: CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * endRadius, y: center.y + CGFloat(Darwin.sin(angle)) * endRadius * squash))
            context.stroke(
                path,
                with: .color(palette.spark.opacity(max(0, 0.42 - local * 0.42))),
                style: StrokeStyle(lineWidth: CGFloat(max(1, 5 - local * 4)), lineCap: .round)
            )
        }
    }

    private func drawBits(context: inout GraphicsContext, center: CGPoint, progress: Double) {
        for index in 0..<12 {
            let angle = Double(index) / 12 * .pi * 2 + 0.16
            let distance = CGFloat(48 + progress * (96 + Double(index % 4) * 12))
            let size = CGFloat(max(3, 11 - progress * 7))
            let yScale: CGFloat = resonance == .rain ? 0.82 : 1
            let point = CGPoint(
                x: center.x + CGFloat(Darwin.cos(angle)) * distance,
                y: center.y + CGFloat(Darwin.sin(angle)) * distance * yScale
            )

            let rect = CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size)
            let path: Path

            if resonance == .rain {
                path = Path(ellipseIn: CGRect(x: rect.minX, y: rect.minY, width: rect.width * 0.72, height: rect.height * 1.25))
            } else if resonance == .silent {
                path = Path(roundedRect: rect, cornerRadius: size / 2)
            } else {
                path = Path(roundedRect: rect, cornerRadius: size * 0.28)
            }

            context.fill(path, with: .color(palette.debris.opacity(max(0, 0.56 - progress * 0.56))))
        }
    }
}

private struct ImpactPalette {
    let ring: Color
    let secondary: Color
    let spark: Color
    let debris: Color
    let glow: Color

    init(resonance: Resonance, skin: InstrumentSkin) {
        switch resonance {
        case .wood:
            switch skin {
            case .classic:
                ring = Color(red: 0.70, green: 0.34, blue: 0.14)
                secondary = Color(red: 1.0, green: 0.68, blue: 0.30)
                spark = Color(red: 0.95, green: 0.50, blue: 0.18)
                debris = Color(red: 0.48, green: 0.24, blue: 0.10)
                glow = Color(red: 1.0, green: 0.56, blue: 0.22)
            case .sunset:
                ring = Color(red: 0.95, green: 0.30, blue: 0.16)
                secondary = Color(red: 1.0, green: 0.68, blue: 0.24)
                spark = Color(red: 1.0, green: 0.45, blue: 0.18)
                debris = Color(red: 0.66, green: 0.20, blue: 0.12)
                glow = Color(red: 1.0, green: 0.58, blue: 0.20)
            case .jade:
                ring = Color(red: 0.28, green: 0.68, blue: 0.48)
                secondary = Color(red: 0.68, green: 0.92, blue: 0.62)
                spark = Color(red: 0.34, green: 0.78, blue: 0.50)
                debris = Color(red: 0.18, green: 0.44, blue: 0.30)
                glow = Color(red: 0.38, green: 0.86, blue: 0.58)
            case .nebula:
                ring = Color(red: 0.50, green: 0.58, blue: 0.88)
                secondary = Color(red: 0.78, green: 0.74, blue: 1.0)
                spark = Color(red: 0.62, green: 0.54, blue: 1.0)
                debris = Color(red: 0.34, green: 0.42, blue: 0.72)
                glow = Color(red: 0.68, green: 0.66, blue: 1.0)
            }
        case .bell:
            ring = Color(red: 0.88, green: 0.62, blue: 0.16)
            secondary = Color(red: 1.0, green: 0.84, blue: 0.34)
            spark = Color(red: 0.96, green: 0.72, blue: 0.22)
            debris = Color(red: 0.64, green: 0.42, blue: 0.12)
            glow = Color(red: 1.0, green: 0.78, blue: 0.24)
        case .rain:
            ring = Color(red: 0.24, green: 0.62, blue: 0.78)
            secondary = Color(red: 0.58, green: 0.86, blue: 0.94)
            spark = Color(red: 0.38, green: 0.74, blue: 0.88)
            debris = Color(red: 0.20, green: 0.52, blue: 0.70)
            glow = Color(red: 0.48, green: 0.80, blue: 0.94)
        case .silent:
            ring = Color(red: 0.56, green: 0.60, blue: 0.78)
            secondary = Color(red: 0.78, green: 0.80, blue: 0.92)
            spark = Color(red: 0.62, green: 0.66, blue: 0.86)
            debris = Color(red: 0.48, green: 0.52, blue: 0.70)
            glow = Color(red: 0.70, green: 0.72, blue: 0.88)
        }
    }
}

private struct StrikeWaveView: View {
    let wave: StrikeWave

    var body: some View {
        TimelineView(.animation) { timeline in
            let duration = 0.9
            let age = timeline.date.timeIntervalSince(wave.birthDate)
            let progress = min(max(age / duration, 0), 1)

            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.52, y: size.height * 0.50)
                drawBaseGlow(context: &context, size: size, center: center, progress: progress)

                switch wave.resonance {
                case .wood:
                    drawWoodImpact(context: &context, size: size, center: center, progress: progress)
                case .bell:
                    drawBellImpact(context: &context, size: size, center: center, progress: progress)
                case .rain:
                    drawRainImpact(context: &context, size: size, center: center, progress: progress)
                case .silent:
                    drawSilentImpact(context: &context, size: size, center: center, progress: progress)
                }
            }
            .blendMode(.screen)
            .opacity(1 - progress * 0.18)
        }
    }

    private func drawBaseGlow(context: inout GraphicsContext, size: CGSize, center: CGPoint, progress: Double) {
        let radius = CGFloat(84 + progress * 190)
        let alpha = max(0, 0.34 * (1 - progress))
        let rect = CGRect(x: center.x - radius / 2, y: center.y - radius / 2, width: radius, height: radius)
        context.fill(Path(ellipseIn: rect), with: .color(wave.color.opacity(alpha)))
    }

    private func drawWoodImpact(context: inout GraphicsContext, size: CGSize, center: CGPoint, progress: Double) {
        for index in 0..<3 {
            let ringProgress = min(1, progress + Double(index) * 0.12)
            let width = CGFloat(max(1, 13 - ringProgress * 11))
            let radius = CGFloat(96 + ringProgress * 188 + Double(index) * 10)
            let rect = CGRect(x: center.x - radius / 2, y: center.y - radius * 0.38, width: radius, height: radius * 0.76)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(wave.color.opacity(max(0, 0.66 - ringProgress * 0.66))),
                style: StrokeStyle(lineWidth: width, lineCap: .round)
            )
        }

        for index in 0..<14 {
            let angle = Double(index) / 14 * .pi * 2 + 0.18
            let startRadius = CGFloat(42 + progress * 24)
            let endRadius = CGFloat(92 + progress * 118 + Double(index % 4) * 8)
            var path = Path()
            path.move(to: CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * startRadius, y: center.y + CGFloat(Darwin.sin(angle)) * startRadius * 0.72))
            path.addLine(to: CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * endRadius, y: center.y + CGFloat(Darwin.sin(angle)) * endRadius * 0.72))
            context.stroke(
                path,
                with: .color(Color(red: 1.0, green: 0.76, blue: 0.36).opacity(max(0, 0.56 - progress * 0.62))),
                style: StrokeStyle(lineWidth: CGFloat(5 - min(3.8, progress * 4)), lineCap: .round)
            )
        }
    }

    private func drawBellImpact(context: inout GraphicsContext, size: CGSize, center: CGPoint, progress: Double) {
        for index in 0..<5 {
            let ringProgress = min(1, progress + Double(index) * 0.09)
            let radius = CGFloat(76 + ringProgress * 230 + Double(index) * 14)
            let rect = CGRect(x: center.x - radius / 2, y: center.y - radius / 2, width: radius, height: radius)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(wave.color.opacity(max(0, 0.58 - ringProgress * 0.58))),
                style: StrokeStyle(lineWidth: CGFloat(max(1, 8 - index)), lineCap: .round, dash: [10, 16])
            )
        }

        for index in 0..<8 {
            let angle = Double(index) / 8 * .pi * 2
            let radius = CGFloat(70 + progress * 150)
            let dotSize = CGFloat(max(3, 14 - progress * 10))
            let point = CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * radius, y: center.y + CGFloat(Darwin.sin(angle)) * radius)
            context.fill(
                Path(ellipseIn: CGRect(x: point.x - dotSize / 2, y: point.y - dotSize / 2, width: dotSize, height: dotSize)),
                with: .color(wave.color.opacity(max(0, 0.72 - progress * 0.72)))
            )
        }
    }

    private func drawRainImpact(context: inout GraphicsContext, size: CGSize, center: CGPoint, progress: Double) {
        for index in 0..<4 {
            let ringProgress = min(1, progress + Double(index) * 0.14)
            let width = CGFloat(max(1, 7 - ringProgress * 5))
            let radius = CGFloat(70 + ringProgress * 205 + Double(index) * 12)
            let rect = CGRect(x: center.x - radius / 2, y: center.y - radius * 0.23, width: radius, height: radius * 0.46)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(wave.color.opacity(max(0, 0.56 - ringProgress * 0.56))),
                style: StrokeStyle(lineWidth: width, lineCap: .round)
            )
        }

        for index in 0..<9 {
            let spread = CGFloat(progress * 120 + Double(index % 3) * 14)
            let x = center.x + CGFloat(index - 4) * 24
            let y = center.y - 72 + spread * 0.38 + CGFloat((index % 2) * 12)
            let height = CGFloat(max(7, 24 - progress * 18))
            let drop = Path(ellipseIn: CGRect(x: x - 4, y: y, width: 8, height: height))
            context.fill(drop, with: .color(Color.white.opacity(max(0, 0.48 - progress * 0.48))))
        }
    }

    private func drawSilentImpact(context: inout GraphicsContext, size: CGSize, center: CGPoint, progress: Double) {
        for index in 0..<3 {
            let ringProgress = min(1, progress + Double(index) * 0.16)
            let sizeValue = CGFloat(118 + ringProgress * 170 + Double(index) * 16)
            let rect = CGRect(x: center.x - sizeValue / 2, y: center.y - sizeValue / 2, width: sizeValue, height: sizeValue)
            context.stroke(
                Path(roundedRect: rect, cornerRadius: 52),
                with: .color(wave.color.opacity(max(0, 0.42 - ringProgress * 0.42))),
                style: StrokeStyle(lineWidth: CGFloat(max(1, 9 - ringProgress * 6)), lineCap: .round)
            )
        }

        let moonRadius = CGFloat(24 + progress * 54)
        let moonRect = CGRect(x: center.x - moonRadius / 2, y: center.y - moonRadius / 2, width: moonRadius, height: moonRadius)
        context.stroke(Path(ellipseIn: moonRect), with: .color(.white.opacity(max(0, 0.24 - progress * 0.24))), lineWidth: 3)
    }
}

private struct StrikeMotion {
    let angle: Double
    let x: CGFloat
    let y: CGFloat
    let scaleX: CGFloat
    let scaleY: CGFloat
    let trail: Double
    let burst: Double
    let shadow: Double

    static let idle = StrikeMotion(
        angle: -38,
        x: 92,
        y: -64,
        scaleX: 1,
        scaleY: 1,
        trail: 0,
        burst: 0,
        shadow: 0.22
    )

    static func value(elapsed: TimeInterval) -> StrikeMotion {
        guard elapsed >= 0, elapsed < 0.46 else { return .idle }

        let t = elapsed / 0.46

        if t < 0.18 {
            let p = easeOut(t / 0.18)
            return StrikeMotion(
                angle: lerp(-38, -61, p),
                x: lerp(92, 112, p),
                y: lerp(-64, -86, p),
                scaleX: 0.98,
                scaleY: 1.04,
                trail: 0,
                burst: 0,
                shadow: lerp(0.22, 0.16, p)
            )
        }

        if t < 0.38 {
            let p = easeInCubic((t - 0.18) / 0.20)
            return StrikeMotion(
                angle: lerp(-61, -7, p),
                x: lerp(112, 48, p),
                y: lerp(-86, -22, p),
                scaleX: lerp(1.0, 1.08, p),
                scaleY: lerp(1.0, 0.91, p),
                trail: min(1, p * 1.35),
                burst: max(0, (p - 0.78) / 0.22),
                shadow: lerp(0.14, 0.38, p)
            )
        }

        if t < 0.68 {
            let p = easeOutBack((t - 0.38) / 0.30)
            let burst = max(0, 1 - ((t - 0.38) / 0.30))
            return StrikeMotion(
                angle: lerp(-7, -48, p),
                x: lerp(48, 88, p),
                y: lerp(-22, -62, p),
                scaleX: lerp(1.08, 0.97, p),
                scaleY: lerp(0.91, 1.05, p),
                trail: burst * 0.78,
                burst: burst,
                shadow: lerp(0.38, 0.20, p)
            )
        }

        let p = easeOut((t - 0.68) / 0.32)
        return StrikeMotion(
            angle: lerp(-48, -38, p),
            x: lerp(88, 92, p),
            y: lerp(-62, -64, p),
            scaleX: lerp(0.97, 1, p),
            scaleY: lerp(1.05, 1, p),
            trail: 0,
            burst: 0,
            shadow: lerp(0.20, 0.22, p)
        )
    }

    private static func lerp(_ start: Double, _ end: Double, _ progress: Double) -> Double {
        start + (end - start) * progress
    }

    private static func lerp(_ start: CGFloat, _ end: CGFloat, _ progress: Double) -> CGFloat {
        start + (end - start) * CGFloat(progress)
    }

    private static func easeOut(_ value: Double) -> Double {
        1 - Darwin.pow(1 - min(max(value, 0), 1), 3)
    }

    private static func easeInCubic(_ value: Double) -> Double {
        let clamped = min(max(value, 0), 1)
        return clamped * clamped * clamped
    }

    private static func easeOutBack(_ value: Double) -> Double {
        let clamped = min(max(value, 0), 1)
        let c1 = 1.70158
        let c3 = c1 + 1
        return 1 + c3 * Darwin.pow(clamped - 1, 3) + c1 * Darwin.pow(clamped - 1, 2)
    }
}

private struct GameStrikeToolView: View {
    let resonance: Resonance
    let skin: InstrumentSkin
    let strikeStart: Date

    private var tint: Color {
        skin.accent(for: resonance)
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let motion = StrikeMotion.value(elapsed: timeline.date.timeIntervalSince(strikeStart))

            ZStack {
                StrikeArcTrailView(color: tint, strength: motion.trail)
                    .frame(width: 270, height: 270)
                    .offset(x: 12, y: -2)

                StrikeBurstView(color: tint, strength: motion.burst)
                    .frame(width: 160, height: 160)
                    .offset(x: 34, y: -4)

                toolSprite(impact: motion.burst)
                    .frame(width: 138, height: 178)
                    .scaleEffect(x: motion.scaleX, y: motion.scaleY, anchor: .bottom)
                    .rotationEffect(.degrees(motion.angle), anchor: .bottom)
                    .offset(x: motion.x, y: motion.y)
                    .shadow(color: .black.opacity(0.12 + motion.shadow), radius: 12 + motion.shadow * 18, x: 0, y: 9 + motion.shadow * 12)
            }
        }
    }

    @ViewBuilder
    private func toolSprite(impact: Double) -> some View {
        switch resonance {
        case .wood:
            GameToolSprite(style: .wood, tint: tint, impact: impact)
        case .bell:
            GameToolSprite(style: .bell, tint: tint, impact: impact)
        case .rain:
            GameToolSprite(style: .rain, tint: tint, impact: impact)
        case .silent:
            GameToolSprite(style: .soft, tint: tint, impact: impact)
        }
    }
}

private enum GameToolStyle {
    case wood
    case bell
    case rain
    case soft
}

private struct GameToolSprite: View {
    let style: GameToolStyle
    let tint: Color
    let impact: Double

    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            drawHandle(in: &context, size: size, centerX: centerX)
            drawHead(in: &context, size: size, centerX: centerX)

            if impact > 0.04 {
                let glow = Path(ellipseIn: CGRect(x: centerX - 44, y: 14, width: 88, height: 74))
                context.fill(glow, with: .color(tint.opacity(impact * 0.22)))
                context.stroke(glow, with: .color(.white.opacity(impact * 0.28)), lineWidth: 2)
            }
        }
    }

    private func drawHandle(in context: inout GraphicsContext, size: CGSize, centerX: CGFloat) {
        let width: CGFloat
        let top: Color
        let bottom: Color

        switch style {
        case .wood:
            width = 27
            top = Color(red: 0.78, green: 0.44, blue: 0.22)
            bottom = Color(red: 0.42, green: 0.22, blue: 0.13)
        case .bell:
            width = 18
            top = Color(red: 0.92, green: 0.74, blue: 0.32)
            bottom = Color(red: 0.56, green: 0.36, blue: 0.14)
        case .rain:
            width = 20
            top = Color(red: 0.36, green: 0.76, blue: 0.88)
            bottom = Color(red: 0.16, green: 0.32, blue: 0.44)
        case .soft:
            width = 24
            top = Color(red: 0.58, green: 0.58, blue: 0.66)
            bottom = Color(red: 0.27, green: 0.28, blue: 0.34)
        }

        let rect = CGRect(x: centerX - width / 2, y: 56, width: width, height: size.height - 28)
        let path = Path(roundedRect: rect, cornerRadius: width / 2)
        context.fill(path, with: .linearGradient(Gradient(colors: [top, bottom]), startPoint: rect.origin, endPoint: CGPoint(x: rect.midX, y: rect.maxY)))

        let highlight = Path(roundedRect: CGRect(x: rect.minX + 4, y: rect.minY + 12, width: max(3, width * 0.18), height: rect.height * 0.72), cornerRadius: 2)
        context.fill(highlight, with: .color(.white.opacity(0.12)))
    }

    private func drawHead(in context: inout GraphicsContext, size: CGSize, centerX: CGFloat) {
        switch style {
        case .wood:
            let rect = CGRect(x: centerX - 57, y: 18, width: 114, height: 64)
            let path = Path(roundedRect: rect, cornerRadius: 25)
            context.fill(path, with: .linearGradient(
                Gradient(colors: [Color(red: 0.96, green: 0.62, blue: 0.31), Color(red: 0.56, green: 0.27, blue: 0.14)]),
                startPoint: rect.origin,
                endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
            ))
            context.stroke(path, with: .color(.white.opacity(0.18)), lineWidth: 2)
            drawHeadLines(in: &context, rect: rect, count: 3)

        case .bell:
            let rect = CGRect(x: centerX - 38, y: 13, width: 76, height: 76)
            let path = Path(ellipseIn: rect)
            context.fill(path, with: .radialGradient(
                Gradient(colors: [Color(red: 1.0, green: 0.90, blue: 0.50), Color(red: 0.74, green: 0.46, blue: 0.18)]),
                center: CGPoint(x: rect.minX + 23, y: rect.minY + 18),
                startRadius: 2,
                endRadius: 54
            ))
            context.stroke(path, with: .color(.white.opacity(0.22)), lineWidth: 2)

        case .rain:
            let drop = rainDropPath(in: CGRect(x: centerX - 36, y: 10, width: 72, height: 88))
            context.fill(drop, with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0.9), Color(red: 0.34, green: 0.76, blue: 0.92)]),
                startPoint: CGPoint(x: centerX, y: 8),
                endPoint: CGPoint(x: centerX, y: 100)
            ))
            context.stroke(drop, with: .color(.white.opacity(0.24)), lineWidth: 2)

        case .soft:
            let rect = CGRect(x: centerX - 47, y: 16, width: 94, height: 72)
            let path = Path(roundedRect: rect, cornerRadius: 30)
            context.fill(path, with: .linearGradient(
                Gradient(colors: [Color(red: 0.80, green: 0.80, blue: 0.88), Color(red: 0.43, green: 0.44, blue: 0.54)]),
                startPoint: rect.origin,
                endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
            ))
            context.stroke(path, with: .color(.white.opacity(0.20)), lineWidth: 2)
        }
    }

    private func drawHeadLines(in context: inout GraphicsContext, rect: CGRect, count: Int) {
        for index in 0..<count {
            var path = Path()
            let y = rect.minY + CGFloat(18 + index * 14)
            path.move(to: CGPoint(x: rect.minX + 18, y: y))
            path.addQuadCurve(to: CGPoint(x: rect.maxX - 16, y: y + 5), control: CGPoint(x: rect.midX, y: y - 13))
            context.stroke(path, with: .color(.white.opacity(0.12)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }

    private func rainDropPath(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY + 18),
            control1: CGPoint(x: rect.maxX - 4, y: rect.minY + 22),
            control2: CGPoint(x: rect.maxX, y: rect.midY - 6)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control1: CGPoint(x: rect.maxX, y: rect.maxY - 12),
            control2: CGPoint(x: rect.midX + 20, y: rect.maxY)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.midY + 18),
            control1: CGPoint(x: rect.midX - 20, y: rect.maxY),
            control2: CGPoint(x: rect.minX, y: rect.maxY - 12)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.minX, y: rect.midY - 6),
            control2: CGPoint(x: rect.minX + 4, y: rect.minY + 22)
        )
        return path
    }
}

private struct StrikeArcTrailView: View {
    let color: Color
    let strength: Double

    var body: some View {
        Canvas { context, size in
            guard strength > 0.01 else { return }

            for index in 0..<4 {
                let offset = CGFloat(index) * 16
                var path = Path()
                path.move(to: CGPoint(x: size.width * 0.72 + offset * 0.35, y: size.height * 0.10 + offset * 0.15))
                path.addQuadCurve(
                    to: CGPoint(x: size.width * 0.58 - offset * 0.22, y: size.height * 0.54 + offset * 0.08),
                    control: CGPoint(x: size.width * 0.92, y: size.height * 0.30 + offset * 0.25)
                )

                let opacity = max(0, strength * (0.34 - Double(index) * 0.065))
                context.stroke(
                    path,
                    with: .color(color.opacity(opacity)),
                    style: StrokeStyle(lineWidth: CGFloat(18 - index * 3), lineCap: .round, lineJoin: .round)
                )
            }
        }
        .blendMode(.screen)
        .opacity(strength)
    }
}

private struct StrikeBurstView: View {
    let color: Color
    let strength: Double

    var body: some View {
        Canvas { context, size in
            guard strength > 0.01 else { return }

            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let ringSize = 54 + strength * 82
            let ring = Path(ellipseIn: CGRect(x: center.x - ringSize / 2, y: center.y - ringSize / 2, width: ringSize, height: ringSize))
            context.stroke(ring, with: .color(color.opacity((1 - strength) * 0.62)), lineWidth: 4)

            for index in 0..<10 {
                let angle = Double(index) / 10 * .pi * 2
                let startRadius = 18 + strength * 16
                let endRadius = 44 + strength * 52 + Double(index % 3) * 5
                let start = CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * startRadius, y: center.y + CGFloat(Darwin.sin(angle)) * startRadius)
                let end = CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * endRadius, y: center.y + CGFloat(Darwin.sin(angle)) * endRadius)
                var path = Path()
                path.move(to: start)
                path.addLine(to: end)
                context.stroke(path, with: .color(color.opacity((1 - strength * 0.72) * 0.58)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
        .blendMode(.screen)
        .opacity(strength)
    }
}

private struct TapParticleView: View {
    let particle: TapParticle
    @State private var flyAway = false

    var body: some View {
        Text(particle.text)
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundStyle(Color(red: 0.26, green: 0.17, blue: 0.10))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.white.opacity(0.88), in: Capsule())
            .overlay(Capsule().stroke(particle.color.opacity(0.36), lineWidth: 1))
            .shadow(color: particle.color.opacity(0.16), radius: 10, x: 0, y: 6)
            .rotationEffect(.degrees(flyAway ? particle.rotation : 0))
            .scaleEffect(flyAway ? 1.06 : 0.72)
            .offset(x: flyAway ? particle.x : 0, y: flyAway ? particle.y : -20)
            .opacity(flyAway ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 0.8)) {
                    flyAway = true
                }
            }
    }
}

private struct ControlToggle: View {
    let title: String
    let icon: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))

                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .foregroundStyle(isOn ? Color.white : Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.68))
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isOn ? Color(red: 0.90, green: 0.48, blue: 0.20) : Color.white.opacity(0.70))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.black.opacity(isOn ? 0 : 0.06), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
private struct ContentViewPreviews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
#endif
