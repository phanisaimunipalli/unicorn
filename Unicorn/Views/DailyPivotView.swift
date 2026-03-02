import SwiftUI

// MARK: - Main Game View

struct DailyPivotView: View {
    @ObservedObject var engine: GameEngine
    @State private var selectedChoice: Decision.ChoiceType? = nil
    @State private var showJourney = false
    @State private var showCard = false

    var body: some View {
        ZStack {
            DarkBackground()

            if let outcome = engine.lastOutcome {
                OutcomeView(outcome: outcome, state: engine.state) {
                    selectedChoice = nil
                    Task { await engine.advanceAfterOutcome() }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .opacity
                ))
                .zIndex(2)
            } else {
                mainContent
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: engine.lastOutcome != nil)
        .sheet(isPresented: $showJourney) {
            JourneyLogView(decisions: engine.decisions)
        }
        .sheet(isPresented: $showCard) {
            UnicornCardView(profile: engine.profile, state: engine.state, decisions: engine.decisions)
        }
        .task {
            await engine.loadNextScenario()
        }
        .fullScreenCover(isPresented: .constant(engine.state.isGameOver)) {
            GameOverView(engine: engine)
        }
    }

    // MARK: - Main Content

    private var mainContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topBar
                    .padding(.top, 16)
                    .padding(.bottom, 20)

                MetricsDashboard(state: engine.state)
                    .padding(.bottom, 14)

                UnicornProgressBar(state: engine.state)
                    .padding(.bottom, 28)

                UnicornDivider()
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)

                if engine.isLoading {
                    loadingCard
                        .padding(.horizontal, 20)
                } else {
                    scenarioSection
                    choiceSection
                }

                if let error = engine.error {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Color.unicornRed.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                }

                Spacer(minLength: 40)
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text(engine.profile.startupName.uppercased())
                    .font(.system(size: 13, weight: .black))
                    .tracking(3)
                    .foregroundStyle(Color.white.opacity(0.9))

                Text(engine.profile.pmArchetype)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.unicornPurple.opacity(0.9))
            }

            Spacer()

            HStack(spacing: 6) {
                // Day badge
                Text("DAY \(engine.state.day)")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.white.opacity(0.9))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(Color.unicornSurface)
                            .overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1))
                    )

                Button { showJourney = true } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.white.opacity(0.5))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.unicornSurface))
                }

                Button { showCard = true } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.white.opacity(0.5))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.unicornSurface))
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Loading Card

    private var loadingCard: some View {
        StartupLoadingCard()
            .padding(.vertical, 4)
    }

    // MARK: - Scenario

    private var scenarioSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel(text: "TURN \(engine.state.day) · INCOMING CRISIS")
                .padding(.horizontal, 20)

            VStack(alignment: .leading, spacing: 14) {
                Text(engine.currentScenario.title)
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                Text(engine.currentScenario.crisisContext)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)

                if !engine.currentScenario.pmPhilosophy.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 11))
                        Text(engine.currentScenario.pmPhilosophy)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(Color.unicornTeal.opacity(0.85))
                    .padding(.top, 2)
                }
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.unicornCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(Color.white.opacity(0.09), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 28)
    }

    // MARK: - Choices

    private var choiceSection: some View {
        VStack(spacing: 14) {
            SectionLabel(text: "MAKE YOUR MOVE")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)

            ChoiceCard(
                type: .safe,
                option: engine.currentScenario.safeOption,
                isSelected: selectedChoice == .safe,
                isDisabled: engine.isLoading || selectedChoice != nil
            ) { makeChoice(.safe) }
            .padding(.horizontal, 20)

            ChoiceCard(
                type: .expert,
                option: engine.currentScenario.expertOption,
                isSelected: selectedChoice == .expert,
                isDisabled: engine.isLoading || selectedChoice != nil
            ) { makeChoice(.expert) }
            .padding(.horizontal, 20)
        }
    }

    private func makeChoice(_ choice: Decision.ChoiceType) {
        withAnimation(.spring(response: 0.3)) { selectedChoice = choice }
        Task { await engine.makeChoice(choice) }
    }
}

// MARK: - Choice Card

struct ChoiceCard: View {
    let type: Decision.ChoiceType
    let option: DailyScenario.ChoiceOption
    let isSelected: Bool
    let isDisabled: Bool
    let action: () -> Void

    @State private var showHint = false
    @State private var isPressed = false

    private var isExpert: Bool { type == .expert }

    private var accentColor: Color { isExpert ? Color.unicornPurple : Color(red: 0.23, green: 0.51, blue: 0.96) }
    private var typeLabel: String { isExpert ? "BOLD MOVE" : "PLAY IT SAFE" }
    private var typeIcon: String { isExpert ? "⚡" : "🛡️" }
    private var bgColor: Color { isExpert ? Color(red: 0.2, green: 0.1, blue: 0.35) : Color(red: 0.1, green: 0.15, blue: 0.3) }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                // Header strip
                HStack(spacing: 8) {
                    Text(typeIcon)
                        .font(.system(size: 14))
                    Text(typeLabel)
                        .font(.system(size: 11, weight: .black))
                        .tracking(2)
                        .foregroundStyle(accentColor)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(accentColor)
                    } else if isExpert {
                        Text("RECOMMENDED BY LENNY")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1)
                            .foregroundStyle(accentColor.opacity(0.6))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 14)

                UnicornDivider()
                    .padding(.horizontal, 20)

                // Content
                VStack(alignment: .leading, spacing: 10) {
                    Text(option.label)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(option.description)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)

                    // Hint toggle
                    Button {
                        withAnimation(.spring(response: 0.3)) { showHint.toggle() }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: showHint ? "chevron.up" : "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                            Text(showHint ? "Hide" : "See trade-off")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(Color.white.opacity(0.3))
                    }

                    if showHint {
                        HStack(alignment: .top, spacing: 10) {
                            Rectangle()
                                .fill(accentColor)
                                .frame(width: 3)
                                .clipShape(RoundedRectangle(cornerRadius: 2))

                            Text(option.hint)
                                .font(.system(size: 13))
                                .foregroundStyle(Color.white.opacity(0.7))
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .background(accentColor.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(isSelected ? bgColor : Color.unicornCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(isSelected ? accentColor.opacity(0.7) : Color.white.opacity(0.09), lineWidth: isSelected ? 1.5 : 1)
                    )
            )
            .shadow(color: isSelected ? accentColor.opacity(0.2) : .clear, radius: 12, y: 4)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isDisabled)
        .opacity(isDisabled && !isSelected ? 0.45 : 1)
    }
}

// MARK: - Startup Loading Card

struct StartupLoadingCard: View {
    @State private var messageIndex = 0
    @State private var pulse = false

    private let messages = [
        "Your board is waiting...",
        "Reading your decision history...",
        "Checking competitor moves...",
        "Analyzing market signals...",
        "Your CTO just Slacked you...",
        "Investor call in 10 minutes...",
        "The team needs an answer...",
        "Runway: 14 months and counting...",
    ]

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color.unicornPurple.opacity(0.15), lineWidth: 2)
                    .frame(width: 56, height: 56)
                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(Color.unicornPurple, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(pulse ? 360 : 0))
                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: pulse)
                Text("⚡")
                    .font(.system(size: 22))
            }

            Text(messages[messageIndex])
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.5))
                .id(messageIndex)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
                .animation(.easeInOut(duration: 0.4), value: messageIndex)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.unicornCard)
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.unicornPurple.opacity(0.15), lineWidth: 1))
        )
        .onAppear {
            pulse = true
            Timer.scheduledTimer(withTimeInterval: 2.2, repeats: true) { _ in
                withAnimation { messageIndex = (messageIndex + 1) % messages.count }
            }
        }
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

// MARK: - Outcome View

struct OutcomeView: View {
    let outcome: GameEngine.OutcomeResult
    let state: GameState
    let onContinue: () -> Void

    @State private var appeared = false

    private var isExpert: Bool { outcome.choice == .expert }
    private var accentColor: Color { isExpert ? Color.unicornPurple : Color(red: 0.23, green: 0.51, blue: 0.96) }

    var body: some View {
        ZStack {
            DarkBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    Spacer(minLength: 60)

                    // Result header
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(accentColor.opacity(0.15))
                                .frame(width: 100, height: 100)
                            Text(isExpert ? "⚡" : "🛡️")
                                .font(.system(size: 52))
                        }

                        VStack(spacing: 6) {
                            Text(isExpert ? "Bold Move" : "Safe Play")
                                .font(.system(size: 30, weight: .black, design: .rounded))
                                .foregroundStyle(.white)

                            Text(isExpert ? "You took the expert path." : "You played it conservative.")
                                .font(.system(size: 15))
                                .foregroundStyle(Color.white.opacity(0.45))
                        }
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)

                    // Outcome narrative
                    VStack(alignment: .leading, spacing: 12) {
                        SectionLabel(text: "WHAT HAPPENED")

                        Text(outcome.narrative)
                            .font(.system(size: 15))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(22)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.unicornCard)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.09), lineWidth: 1))
                    )
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)

                    // PM Insight
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 18))
                            .foregroundStyle(Color.unicornTeal)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "PM INSIGHT FROM LENNY'S PODCAST")
                            Text(outcome.pmInsight)
                                .font(.system(size: 14))
                                .foregroundStyle(Color.white.opacity(0.75))
                                .lineSpacing(4)
                                .italic()
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.unicornTeal.opacity(0.07))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.unicornTeal.opacity(0.2), lineWidth: 1))
                    )
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)

                    // Updated metrics
                    MetricsDashboard(state: state)
                        .opacity(appeared ? 1 : 0)

                    // Next button
                    Button(action: onContinue) {
                        HStack(spacing: 8) {
                            Text("Next Challenge")
                                .font(.system(size: 17, weight: .bold))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 14, weight: .bold))
                        }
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
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)

                    Spacer(minLength: 40)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
                appeared = true
            }
        }
    }
}
