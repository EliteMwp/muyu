import SwiftUI

struct RewardsView: View {
    @AppStorage("muyu.totalHits") private var totalHits = 0
    @AppStorage("muyu.spentMerits") private var spentMerits = 0
    @AppStorage("muyu.unlockedRewards") private var unlockedRewards = ""
    @AppStorage("muyu.equippedSkin") private var equippedSkin = InstrumentSkin.classic.rawValue
    @AppStorage("muyu.equippedSoundPack") private var equippedSoundPack = SoundPack.clean.rawValue

    private var unlockedIDs: Set<String> {
        Set(unlockedRewards.split(separator: ",").map(String.init))
    }

    private var availableMerits: Int {
        max(0, totalHits - spentMerits)
    }

    private var rewardItems: [RewardItem] {
        [
            RewardItem(
                id: "skin.classic",
                kind: .skin,
                title: InstrumentSkin.classic.title,
                subtitle: InstrumentSkin.classic.subtitle,
                cost: 0,
                requiredHits: 0,
                icon: InstrumentSkin.classic.icon,
                skin: .classic,
                soundPack: nil
            ),
            RewardItem(
                id: "sound.clean",
                kind: .sound,
                title: SoundPack.clean.title,
                subtitle: SoundPack.clean.subtitle,
                cost: 0,
                requiredHits: 0,
                icon: SoundPack.clean.icon,
                skin: nil,
                soundPack: .clean
            )
        ] + RewardCatalog.items
    }

    private var unlockedCount: Int {
        rewardItems.filter(isUnlocked).count
    }

    var body: some View {
        ZStack {
            RewardBackground(tint: currentSkin.glow)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    rewardHeader
                    equippedPanel
                    rewardSection(title: "皮肤奖励", kind: .skin)
                    rewardSection(title: "音效奖励", kind: .sound)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 104)
            }
        }
    }

    private var rewardHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("功德商店")
                        .font(.system(size: 31, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))

                    Text("敲击会累积功德，达到门槛后可兑换皮肤和音效。")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: "gift.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color(red: 0.95, green: 0.62, blue: 0.32))
                    .frame(width: 48, height: 48)
                    .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 10) {
                RewardStatTile(title: "可用功德", value: "\(availableMerits)", icon: "sparkles", tint: Color(red: 0.43, green: 0.83, blue: 0.68))
                RewardStatTile(title: "累计敲击", value: "\(totalHits)", icon: "hand.tap.fill", tint: Color(red: 0.95, green: 0.62, blue: 0.32))
                RewardStatTile(title: "已拥有", value: "\(unlockedCount)", icon: "checkmark.seal.fill", tint: Color(red: 0.58, green: 0.50, blue: 1.0))
            }
        }
        .padding(18)
        .background(.white.opacity(0.74), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: Color(red: 0.34, green: 0.20, blue: 0.10).opacity(0.10), radius: 16, x: 0, y: 8)
    }

    private var equippedPanel: some View {
        HStack(spacing: 12) {
            EquippedTile(
                title: "当前皮肤",
                value: currentSkin.title,
                icon: currentSkin.icon,
                tint: currentSkin.glow
            )

            EquippedTile(
                title: "当前音效",
                value: currentSoundPack.title,
                icon: currentSoundPack.icon,
                tint: Color(red: 0.44, green: 0.74, blue: 0.86)
            )
        }
    }

    private var currentSkin: InstrumentSkin {
        InstrumentSkin(rawValue: equippedSkin) ?? .classic
    }

    private var currentSoundPack: SoundPack {
        SoundPack(rawValue: equippedSoundPack) ?? .clean
    }

    private func rewardSection(title: String, kind: RewardKind) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))

            VStack(spacing: 10) {
                ForEach(rewardItems.filter { $0.kind == kind }) { item in
                    RewardCard(
                        item: item,
                        status: status(for: item),
                        progress: progress(for: item),
                        actionTitle: actionTitle(for: item),
                        action: {
                            handle(item)
                        }
                    )
                }
            }
        }
    }

    private func status(for item: RewardItem) -> RewardCard.Status {
        if isEquipped(item) {
            return .equipped
        }

        if isUnlocked(item) {
            return .owned
        }

        if totalHits < item.requiredHits {
            return .locked
        }

        if availableMerits < item.cost {
            return .insufficient
        }

        return .available
    }

    private func progress(for item: RewardItem) -> Double {
        guard item.requiredHits > 0 else { return 1 }
        return min(1, Double(totalHits) / Double(item.requiredHits))
    }

    private func actionTitle(for item: RewardItem) -> String {
        switch status(for: item) {
        case .equipped:
            return "已装备"
        case .owned:
            return "装备"
        case .available:
            return item.cost == 0 ? "装备" : "兑换"
        case .insufficient:
            return "功德不足"
        case .locked:
            return "未达成"
        }
    }

    private func handle(_ item: RewardItem) {
        switch status(for: item) {
        case .equipped, .locked, .insufficient:
            HapticEngine.shared.selection()
            return
        case .owned:
            equip(item)
        case .available:
            redeem(item)
        }
    }

    private func redeem(_ item: RewardItem) {
        guard item.cost <= availableMerits, totalHits >= item.requiredHits else { return }

        var ids = unlockedIDs
        ids.insert(item.id)
        unlockedRewards = ids.sorted().joined(separator: ",")
        spentMerits += item.cost
        equip(item)
    }

    private func equip(_ item: RewardItem) {
        if let skin = item.skin {
            equippedSkin = skin.rawValue
        }

        if let soundPack = item.soundPack {
            equippedSoundPack = soundPack.rawValue
        }

        HapticEngine.shared.selection()
    }

    private func isUnlocked(_ item: RewardItem) -> Bool {
        item.cost == 0 || unlockedIDs.contains(item.id)
    }

    private func isEquipped(_ item: RewardItem) -> Bool {
        if let skin = item.skin {
            return equippedSkin == skin.rawValue
        }

        if let soundPack = item.soundPack {
            return equippedSoundPack == soundPack.rawValue
        }

        return false
    }
}

private struct RewardBackground: View {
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

private struct RewardStatTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(tint)

            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))
                .lineLimit(1)
                .minimumScaleFactor(0.68)

            Text(title)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.62))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.76), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: tint.opacity(0.09), radius: 10, x: 0, y: 6)
    }
}

private struct EquippedTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.62))

                Text(value)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.white.opacity(0.74), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: tint.opacity(0.08), radius: 12, x: 0, y: 6)
    }
}

private struct RewardCard: View {
    enum Status {
        case equipped
        case owned
        case available
        case insufficient
        case locked
    }

    let item: RewardItem
    let status: Status
    let progress: Double
    let actionTitle: String
    let action: () -> Void

    private var tint: Color {
        if let skin = item.skin {
            return skin.glow
        }

        if let sound = item.soundPack {
            switch sound {
            case .clean:
                return Color(red: 0.44, green: 0.74, blue: 0.86)
            case .deepWood:
                return Color(red: 0.92, green: 0.56, blue: 0.28)
            case .crystal:
                return Color(red: 0.58, green: 0.72, blue: 1.0)
            case .mist:
                return Color(red: 0.52, green: 0.82, blue: 0.78)
            }
        }

        return Color(red: 0.95, green: 0.62, blue: 0.32)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 13) {
                Image(systemName: item.icon)
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(tint)
                    .frame(width: 48, height: 48)
                    .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(item.title)
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color(red: 0.24, green: 0.16, blue: 0.11))

                        Text(item.kind.title)
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(tint)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(tint.opacity(0.14), in: Capsule())
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                    Text(item.subtitle)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.66))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            if item.requiredHits > 0 {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(item.requirementText)
                        Spacer()
                        Text("\(min(item.requiredHits, max(0, Int(Double(item.requiredHits) * progress)))) / \(item.requiredHits)")
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.56))

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.black.opacity(0.07))

                            Capsule()
                                .fill(tint.opacity(0.74))
                                .frame(width: max(8, proxy.size.width * progress))
                        }
                    }
                    .frame(height: 7)
                }
            }

            HStack {
                Label(item.cost == 0 ? "默认拥有" : "\(item.cost) 功德", systemImage: item.cost == 0 ? "checkmark.circle.fill" : "sparkles")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.72))

                Spacer()

                Button(action: action) {
                    Text(actionTitle)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(buttonForeground)
                        .frame(width: 82, height: 36)
                        .background(buttonBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(status == .equipped || status == .locked || status == .insufficient)
            }
        }
        .padding(14)
        .background(.white.opacity(0.76), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(status == .equipped ? tint.opacity(0.62) : Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: tint.opacity(status == .equipped ? 0.13 : 0.08), radius: 12, x: 0, y: 7)
    }

    private var buttonForeground: Color {
        switch status {
        case .available, .owned:
            return Color.white
        case .equipped:
            return tint
        case .insufficient, .locked:
            return Color(red: 0.45, green: 0.35, blue: 0.27).opacity(0.44)
        }
    }

    private var buttonBackground: Color {
        switch status {
        case .available, .owned:
            return tint
        case .equipped:
            return tint.opacity(0.14)
        case .insufficient, .locked:
            return Color.black.opacity(0.06)
        }
    }
}
