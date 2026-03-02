import SwiftUI
import Charts

struct UnicornCardView: View {
    let profile: StartupProfile
    let state: GameState
    let decisions: [Decision]
    @Environment(\.dismiss) var dismiss

    @State private var cardImage: Image? = nil
    @State private var isRendering = false

    var body: some View {
        ZStack {
            DarkBackground()

            VStack(spacing: 24) {
                HStack {
                    Text("UNICORN CARD")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                // The card itself (rendered for export)
                ShareableCard(profile: profile, state: state, decisions: decisions)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, 24)
                    .shadow(color: .purple.opacity(0.4), radius: 20)

                // Share button
                ShareLink(
                    item: renderedCardImage(),
                    preview: SharePreview(
                        "My Unicorn Journey — \(profile.startupName)",
                        image: renderedCardImage()
                    )
                ) {
                    Label("Share My Journey", systemImage: "square.and.arrow.up")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(
                                colors: [.purple, .indigo],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 24)

                Spacer()
            }
        }
    }

    @MainActor
    private func renderedCardImage() -> Image {
        let renderer = ImageRenderer(
            content: ShareableCard(profile: profile, state: state, decisions: decisions)
                .frame(width: 400, height: 560)
        )
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage {
            return Image(uiImage: uiImage)
        }
        return Image(systemName: "photo")
    }
}

// MARK: - Shareable Card

struct ShareableCard: View {
    let profile: StartupProfile
    let state: GameState
    let decisions: [Decision]

    private var expertRate: Double {
        guard !decisions.isEmpty else { return 0 }
        return Double(decisions.filter { $0.wasExpert }.count) / Double(decisions.count)
    }

    private var valuationHistory: [Double] {
        var vals: [Double] = [Constants.startingValuation]
        for d in decisions { vals.append(d.valuationAfter) }
        return vals
    }

    var body: some View {
        ZStack {
            // Dark gradient bg for card
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.04, blue: 0.14), Color(red: 0.12, green: 0.05, blue: 0.22)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Glow orb
            Circle()
                .fill(RadialGradient(colors: [.purple.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 150))
                .frame(width: 300, height: 300)
                .offset(x: -60, y: -100)

            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack {
                    Text("🦄")
                        .font(.system(size: 36))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("UNICORN")
                            .font(.system(size: 13, weight: .black))
                            .tracking(4)
                            .foregroundStyle(.white.opacity(0.5))
                        Text(profile.startupName)
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("DAY \(state.day)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.5))
                        Text(state.formattedValuation)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.green)
                    }
                }

                // Archetype badge
                Text(profile.pmArchetype)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.purple.opacity(0.9))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.purple.opacity(0.15))
                    .clipShape(Capsule())

                // Valuation sparkline
                if valuationHistory.count > 1 {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("VALUATION GROWTH")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.4))
                            .tracking(2)

                        Chart {
                            ForEach(Array(valuationHistory.enumerated()), id: \.offset) { i, val in
                                LineMark(
                                    x: .value("Day", i),
                                    y: .value("Val", val)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.purple, .teal],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                AreaMark(
                                    x: .value("Day", i),
                                    y: .value("Val", val)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.purple.opacity(0.3), .clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                            }
                        }
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .frame(height: 80)
                    }
                }

                // Stats row
                HStack(spacing: 0) {
                    statCell(value: "\(decisions.count)", label: "Decisions")
                    Divider().background(.white.opacity(0.1)).frame(height: 36)
                    statCell(value: "\(Int(expertRate * 100))%", label: "Expert Rate")
                    Divider().background(.white.opacity(0.1)).frame(height: 36)
                    statCell(value: "\(state.streak)d", label: "Streak")
                }
                .padding(.vertical, 12)
                .background(.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Metrics
                HStack(spacing: 12) {
                    miniMetric(icon: "🛠️", label: "Product", value: state.productHealth)
                    miniMetric(icon: "🤝", label: "Trust", value: state.teamTrust)
                }

                Spacer()

                // Footer
                HStack {
                    Text("Powered by Lenny's Podcast × Gemini")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.3))
                    Spacer()
                    Text("unicorn.app")
                        .font(.caption2)
                        .foregroundStyle(.purple.opacity(0.6))
                }
            }
            .padding(24)
        }
        .frame(width: 400, height: 560)
    }

    private func statCell(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
    }

    private func miniMetric(icon: String, label: String, value: Int) -> some View {
        HStack(spacing: 8) {
            Text(icon)
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.4))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(.white.opacity(0.1))
                            .frame(height: 6)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(LinearGradient(colors: [.purple, .teal], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * Double(value) / 100, height: 6)
                    }
                }
                .frame(height: 6)
            }
            Text("\(value)%")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }
}
