import SwiftUI

// MARK: - Single Metric Tile

struct MetricTile: View {
    let icon: String
    let label: String
    let displayValue: String
    let progress: Double        // 0–1
    let color: Color
    let isAlert: Bool

    @State private var animatedProgress: Double = 0

    var body: some View {
        VStack(spacing: 10) {
            // Icon + value
            VStack(spacing: 4) {
                Text(icon)
                    .font(.system(size: 22))

                AnimatedCounter(value: displayValue)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(isAlert ? Color.unicornRed : .white)
            }

            // Progress bar (vertical)
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.07))
                    .frame(width: 6, height: 56)

                RoundedRectangle(cornerRadius: 4)
                    .fill(isAlert ? Color.unicornRed : color)
                    .frame(width: 6, height: max(4, 56 * animatedProgress))
                    .shadow(color: (isAlert ? Color.unicornRed : color).opacity(0.6), radius: 4)
                    .animation(.spring(response: 0.7, dampingFraction: 0.65), value: animatedProgress)
            }

            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Color.white.opacity(0.35))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.unicornCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isAlert ? Color.unicornRed.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 1)
                )
        )
        .onAppear { animatedProgress = progress }
        .onChange(of: progress) { _, v in animatedProgress = v }
    }
}

// MARK: - Metrics Row

struct MetricsDashboard: View {
    let state: GameState

    private var healthAlert: Bool { state.productHealth < 25 }
    private var trustAlert: Bool { state.teamTrust < 25 }

    var body: some View {
        HStack(spacing: 10) {
            MetricTile(
                icon: "📈",
                label: "VALUATION",
                displayValue: state.formattedValuation,
                progress: state.unicornProgress,
                color: Color.unicornGold,
                isAlert: false
            )
            MetricTile(
                icon: "🛠️",
                label: "PRODUCT",
                displayValue: "\(state.productHealth)%",
                progress: Double(state.productHealth) / 100,
                color: Color.unicornTeal,
                isAlert: healthAlert
            )
            MetricTile(
                icon: "🤝",
                label: "TRUST",
                displayValue: "\(state.teamTrust)%",
                progress: Double(state.teamTrust) / 100,
                color: Color.unicornPurple,
                isAlert: trustAlert
            )
            MetricTile(
                icon: "🔥",
                label: "STREAK",
                displayValue: "\(state.streak)d",
                progress: min(Double(state.streak) / 30, 1.0),
                color: Color(red: 1, green: 0.45, blue: 0.1),
                isAlert: false
            )
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Unicorn Progress Bar

struct UnicornProgressBar: View {
    let state: GameState
    @State private var animatedProgress: Double = 0

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("🦄")
                    .font(.system(size: 13))
                Text("UNICORN PROGRESS")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(Color.white.opacity(0.35))
                Spacer()
                AnimatedCounter(value: state.formattedValuation)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.unicornGold)
                Text(" / $1B")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.white.opacity(0.3))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.07))

                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [Color.unicornPurple, Color.unicornTeal],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * animatedProgress)
                        .shadow(color: Color.unicornPurple.opacity(0.5), radius: 6)
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: animatedProgress)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 20)
        .onAppear { animatedProgress = state.unicornProgress }
        .onChange(of: state.unicornProgress) { _, v in animatedProgress = v }
    }
}
