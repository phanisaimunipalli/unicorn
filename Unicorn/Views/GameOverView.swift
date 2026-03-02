import SwiftUI

struct GameOverView: View {
    @ObservedObject var engine: GameEngine
    @State private var showCard = false
    @State private var appeared = false

    private var isWin: Bool { engine.state.status == .unicornAchieved }
    private var accentColor: Color { isWin ? Color.unicornGold : Color.unicornRed }

    var body: some View {
        ZStack {
            DarkBackground()

            // Glow
            Circle()
                .fill(RadialGradient(
                    colors: [accentColor.opacity(0.25), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: 200
                ))
                .frame(width: 400, height: 400)
                .offset(y: -200)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    Spacer(minLength: 70)

                    // Hero
                    VStack(spacing: 18) {
                        Text(isWin ? "🦄" : "💀")
                            .font(.system(size: 88))
                            .scaleEffect(appeared ? 1 : 0.4)
                            .animation(.spring(response: 0.6, dampingFraction: 0.6), value: appeared)

                        VStack(spacing: 8) {
                            Text(isWin ? "UNICORN STATUS" : "STARTUP FAILED")
                                .font(.system(size: 30, weight: .black, design: .rounded))
                                .tracking(2)
                                .foregroundStyle(.white)

                            Text(isWin ? "You built a billion-dollar company. The PM gods are pleased." : failureReason)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.white.opacity(0.5))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                                .lineSpacing(4)
                        }
                    }
                    .opacity(appeared ? 1 : 0)

                    // Stats grid
                    VStack(spacing: 14) {
                        SectionLabel(text: "FINAL REPORT")
                            .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: 10) {
                            statTile(value: "Day \(engine.state.day)", label: "SURVIVED", color: .white)
                            statTile(value: "\(engine.decisions.count)", label: "DECISIONS", color: Color.unicornTeal)
                            statTile(value: expertRate, label: "BOLD RATE", color: Color.unicornPurple)
                        }

                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Peak Valuation")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.white.opacity(0.4))
                                Text(engine.state.formattedValuation)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(Color.unicornGold)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 3) {
                                Text("PM Archetype")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.white.opacity(0.4))
                                Text(engine.profile.pmArchetype)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color.unicornPurple)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.unicornCard)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        )
                    }
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)

                    // Metric snapshot
                    MetricsDashboard(state: engine.state)
                        .opacity(appeared ? 1 : 0)

                    // Actions
                    VStack(spacing: 12) {
                        Button { showCard = true } label: {
                            Label("Share My Journey", systemImage: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 58)
                                .background(
                                    LinearGradient(
                                        colors: [accentColor, accentColor.opacity(0.7)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                .shadow(color: accentColor.opacity(0.35), radius: 14, y: 5)
                        }

                        Button { engine.resetGame() } label: {
                            Text("Start a New Startup")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.unicornSurface)
                                .foregroundStyle(Color.white.opacity(0.6))
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18)
                                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                                )
                        }
                    }
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)

                    Spacer(minLength: 40)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5).delay(0.2)) { appeared = true }
        }
        .sheet(isPresented: $showCard) {
            UnicornCardView(profile: engine.profile, state: engine.state, decisions: engine.decisions)
        }
    }

    private var failureReason: String {
        if engine.state.productHealth <= 0 { return "Technical debt consumed you.\nYour product fell apart." }
        if engine.state.teamTrust <= 0 { return "Your team lost faith in you.\nA startup is only as strong as its people." }
        return "The market was unforgiving."
    }

    private var expertRate: String {
        guard !engine.decisions.isEmpty else { return "0%" }
        let rate = Double(engine.decisions.filter { $0.wasExpert }.count) / Double(engine.decisions.count)
        return "\(Int(rate * 100))%"
    }

    private func statTile(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 5) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.white.opacity(0.3))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.unicornCard)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.07), lineWidth: 1))
        )
    }
}
