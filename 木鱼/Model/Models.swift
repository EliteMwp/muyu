import SwiftUI

enum Resonance: String, CaseIterable, Identifiable {
    case wood
    case bell
    case rain
    case silent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wood:
            return "木鱼"
        case .bell:
            return "清铃"
        case .rain:
            return "雨滴"
        case .silent:
            return "轻息"
        }
    }

    var icon: String {
        switch self {
        case .wood:
            return "circle.hexagongrid.fill"
        case .bell:
            return "bell.fill"
        case .rain:
            return "cloud.rain.fill"
        case .silent:
            return "moon.zzz.fill"
        }
    }

    var tint: Color {
        switch self {
        case .wood:
            return Color(red: 0.95, green: 0.62, blue: 0.32)
        case .bell:
            return Color(red: 0.94, green: 0.82, blue: 0.38)
        case .rain:
            return Color(red: 0.44, green: 0.74, blue: 0.86)
        case .silent:
            return Color(red: 0.67, green: 0.69, blue: 0.78)
        }
    }

    var particleSymbol: String {
        switch self {
        case .wood:
            return "功德 +1"
        case .bell:
            return "叮"
        case .rain:
            return "滴"
        case .silent:
            return "+1"
        }
    }

    var baseFrequency: Double {
        switch self {
        case .wood:
            return 176
        case .bell:
            return 920
        case .rain:
            return 520
        case .silent:
            return 0
        }
    }

    var harmonic: Double {
        switch self {
        case .wood:
            return 1.82
        case .bell:
            return 2.34
        case .rain:
            return 1.16
        case .silent:
            return 1
        }
    }

    var decay: Double {
        switch self {
        case .wood:
            return 26
        case .bell:
            return 7
        case .rain:
            return 18
        case .silent:
            return 1
        }
    }

    var noiseAmount: Double {
        switch self {
        case .wood:
            return 0.34
        case .bell:
            return 0.03
        case .rain:
            return 0.48
        case .silent:
            return 0
        }
    }

    var duration: Double {
        switch self {
        case .wood:
            return 0.24
        case .bell:
            return 0.72
        case .rain:
            return 0.34
        case .silent:
            return 0
        }
    }
}

struct TapParticle: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let x: CGFloat
    let y: CGFloat
    let rotation: Double
}

enum InstrumentSkin: String, CaseIterable, Identifiable {
    case classic
    case sunset
    case jade
    case nebula

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic:
            return "原木"
        case .sunset:
            return "夕照"
        case .jade:
            return "青玉"
        case .nebula:
            return "晴空"
        }
    }

    var subtitle: String {
        switch self {
        case .classic:
            return "稳定、温暖、最像木鱼"
        case .sunset:
            return "橙金高光，敲击更醒目"
        case .jade:
            return "清冷青绿色，适合慢节奏"
        case .nebula:
            return "浅蓝紫高光，波纹更通透"
        }
    }

    var icon: String {
        switch self {
        case .classic:
            return "circle.hexagongrid.fill"
        case .sunset:
            return "sunset.fill"
        case .jade:
            return "leaf.fill"
        case .nebula:
            return "cloud.sun.fill"
        }
    }

    var glow: Color {
        switch self {
        case .classic:
            return Color(red: 0.95, green: 0.62, blue: 0.32)
        case .sunset:
            return Color(red: 1.0, green: 0.44, blue: 0.25)
        case .jade:
            return Color(red: 0.32, green: 0.86, blue: 0.68)
        case .nebula:
            return Color(red: 0.58, green: 0.50, blue: 1.0)
        }
    }

    func accent(for resonance: Resonance) -> Color {
        switch self {
        case .classic:
            return resonance.tint
        case .sunset:
            return Color(red: 1.0, green: 0.52, blue: resonance == .rain ? 0.40 : 0.22)
        case .jade:
            return Color(red: 0.34, green: 0.86, blue: resonance == .bell ? 0.52 : 0.72)
        case .nebula:
            return Color(red: resonance == .wood ? 0.74 : 0.54, green: 0.54, blue: 1.0)
        }
    }
}

enum SoundPack: String, CaseIterable, Identifiable {
    case clean
    case deepWood
    case crystal
    case mist

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clean:
            return "本味"
        case .deepWood:
            return "沉木"
        case .crystal:
            return "晶铃"
        case .mist:
            return "雾雨"
        }
    }

    var subtitle: String {
        switch self {
        case .clean:
            return "干净短促，默认音色"
        case .deepWood:
            return "低频更厚，敲击更沉"
        case .crystal:
            return "高频更亮，带一点清脆尾音"
        case .mist:
            return "更柔、更松，适合睡前"
        }
    }

    var icon: String {
        switch self {
        case .clean:
            return "speaker.wave.2.fill"
        case .deepWood:
            return "waveform.path"
        case .crystal:
            return "diamond.fill"
        case .mist:
            return "cloud.fog.fill"
        }
    }

    var volumeMultiplier: Double {
        switch self {
        case .clean:
            return 0.82
        case .deepWood:
            return 0.92
        case .crystal:
            return 0.76
        case .mist:
            return 0.66
        }
    }

    var pitchMultiplier: Double {
        switch self {
        case .clean:
            return 1
        case .deepWood:
            return 0.82
        case .crystal:
            return 1.22
        case .mist:
            return 0.94
        }
    }

    var noiseMultiplier: Double {
        switch self {
        case .clean:
            return 0.34
        case .deepWood:
            return 0.20
        case .crystal:
            return 0.12
        case .mist:
            return 0.26
        }
    }
}

enum RewardKind: String {
    case skin
    case sound

    var title: String {
        switch self {
        case .skin:
            return "皮肤"
        case .sound:
            return "音效"
        }
    }
}

struct RewardItem: Identifiable {
    let id: String
    let kind: RewardKind
    let title: String
    let subtitle: String
    let cost: Int
    let requiredHits: Int
    let icon: String
    let skin: InstrumentSkin?
    let soundPack: SoundPack?

    var requirementText: String {
        "累计 \(requiredHits) 次后可兑换"
    }
}

enum RewardCatalog {
    static let items: [RewardItem] = [
        RewardItem(
            id: "skin.sunset",
            kind: .skin,
            title: InstrumentSkin.sunset.title,
            subtitle: InstrumentSkin.sunset.subtitle,
            cost: 180,
            requiredHits: 120,
            icon: InstrumentSkin.sunset.icon,
            skin: .sunset,
            soundPack: nil
        ),
        RewardItem(
            id: "sound.deepWood",
            kind: .sound,
            title: SoundPack.deepWood.title,
            subtitle: SoundPack.deepWood.subtitle,
            cost: 260,
            requiredHits: 220,
            icon: SoundPack.deepWood.icon,
            skin: nil,
            soundPack: .deepWood
        ),
        RewardItem(
            id: "skin.jade",
            kind: .skin,
            title: InstrumentSkin.jade.title,
            subtitle: InstrumentSkin.jade.subtitle,
            cost: 420,
            requiredHits: 360,
            icon: InstrumentSkin.jade.icon,
            skin: .jade,
            soundPack: nil
        ),
        RewardItem(
            id: "sound.crystal",
            kind: .sound,
            title: SoundPack.crystal.title,
            subtitle: SoundPack.crystal.subtitle,
            cost: 520,
            requiredHits: 480,
            icon: SoundPack.crystal.icon,
            skin: nil,
            soundPack: .crystal
        ),
        RewardItem(
            id: "sound.mist",
            kind: .sound,
            title: SoundPack.mist.title,
            subtitle: SoundPack.mist.subtitle,
            cost: 720,
            requiredHits: 650,
            icon: SoundPack.mist.icon,
            skin: nil,
            soundPack: .mist
        ),
        RewardItem(
            id: "skin.nebula",
            kind: .skin,
            title: InstrumentSkin.nebula.title,
            subtitle: InstrumentSkin.nebula.subtitle,
            cost: 900,
            requiredHits: 800,
            icon: InstrumentSkin.nebula.icon,
            skin: .nebula,
            soundPack: nil
        )
    ]
}
