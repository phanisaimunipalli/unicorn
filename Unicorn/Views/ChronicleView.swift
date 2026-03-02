import SwiftUI

// MARK: - Journey Log (renamed from Chronicle)

struct JourneyLogView: View {
    let decisions: [Decision]
    @Environment(\.dismiss) var dismiss

    var expertCount: Int { decisions.filter { $0.wasExpert }.count }
    var expertRate: Int {
        guard !decisions.isEmpty else { return 0 }
        return Int(Double(expertCount) / Double(decisions.count) * 100)
    }

    var body: some View {
        ZStack {
            DarkBackground()

            VStack(spacing: 0) {
                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("JOURNEY LOG")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(decisions.count) decisions · \(expertRate)% bold moves")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.white.opacity(0.35))
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.5))
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color.unicornSurface))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 20)

                // Summary row
                if !decisions.isEmpty {
                    HStack(spacing: 10) {
                        summaryTile(value: "\(decisions.count)", label: "Decisions", color: .white)
                        summaryTile(value: "\(expertRate)%", label: "Bold Rate", color: Color.unicornPurple)
                        summaryTile(value: "\(expertCount)", label: "Expert Moves", color: Color.unicornTeal)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)

                    UnicornDivider()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 4)
                }

                if decisions.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Text("📜")
                            .font(.system(size: 44))
                        Text("Your story begins now.")
                            .font(.system(size: 16))
                            .foregroundStyle(Color.white.opacity(0.3))
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 0, pinnedViews: []) {
                            ForEach(decisions.reversed()) { decision in
                                JourneyRow(decision: decision)
                                    .padding(.horizontal, 20)
                            }
                        }
                        .padding(.top, 8)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
    }

    private func summaryTile(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .tracking(1)
                .foregroundStyle(Color.white.opacity(0.3))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.unicornCard)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.07), lineWidth: 1))
        )
    }
}

// MARK: - Journey Row

struct JourneyRow: View {
    let decision: Decision
    @State private var expanded = false

    private var accentColor: Color { decision.wasExpert ? Color.unicornPurple : Color(red: 0.23, green: 0.51, blue: 0.96) }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.35)) { expanded.toggle() }
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        // Day pill
                        Text("DAY \(decision.day)")
                            .font(.system(size: 10, weight: .black))
                            .tracking(1.5)
                            .foregroundStyle(accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(accentColor.opacity(0.12)))

                        Spacer()

                        Text(decision.wasExpert ? "⚡ Bold" : "🛡️ Safe")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.35))

                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.25))
                    }

                    Text(decision.scenarioTitle)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)

                    // Delta badges
                    HStack(spacing: 8) {
                        deltaBadge(value: decision.deltaHealth, label: "Product")
                        deltaBadge(value: decision.deltaTrust, label: "Trust")
                        valDelta(value: decision.deltaValuation)
                    }

                    if expanded {
                        VStack(alignment: .leading, spacing: 10) {
                            UnicornDivider()

                            Text(decision.outcomeNarrative)
                                .font(.system(size: 13))
                                .foregroundStyle(Color.white.opacity(0.6))
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "sparkle")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.unicornTeal)
                                Text(decision.pmInsight)
                                    .font(.system(size: 12))
                                    .italic()
                                    .foregroundStyle(Color.unicornTeal.opacity(0.8))
                                    .lineSpacing(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(expanded ? Color(red: 0.14, green: 0.12, blue: 0.26) : Color.unicornCard)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(expanded ? accentColor.opacity(0.2) : Color.white.opacity(0.07), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.vertical, 5)
        }
    }

    private func deltaBadge(value: Int, label: String) -> some View {
        Text("\(value >= 0 ? "+" : "")\(value) \(label)")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(value >= 0 ? Color.unicornGreen : Color.unicornRed)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill((value >= 0 ? Color.unicornGreen : Color.unicornRed).opacity(0.1)))
    }

    private func valDelta(value: Double) -> some View {
        let abs = Swift.abs(value)
        let label: String = {
            if abs >= 1_000_000 { return String(format: "%@$%.1fM", value >= 0 ? "+" : "-", abs / 1_000_000) }
            return String(format: "%@$%.0fK", value >= 0 ? "+" : "-", abs / 1_000)
        }()
        return Text(label)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(value >= 0 ? Color.unicornGold : Color.unicornRed)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill((value >= 0 ? Color.unicornGold : Color.unicornRed).opacity(0.1)))
    }
}
