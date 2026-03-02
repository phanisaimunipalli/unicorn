import Foundation

@MainActor
final class GameEngine: ObservableObject {
    static let shared = GameEngine()

    @Published var profile: StartupProfile = .empty
    @Published var state: GameState = .new
    @Published var decisions: [Decision] = []
    @Published var currentScenario: DailyScenario = .placeholder
    @Published var isLoading: Bool = false
    @Published var error: String? = nil
    @Published var lastOutcome: OutcomeResult? = nil

    struct OutcomeResult: Equatable {
        let narrative: String
        let pmInsight: String
        let choice: Decision.ChoiceType
    }

    private let storage = LocalStorage.shared
    private let gemini = GeminiService.shared

    // MARK: - Boot

    func bootExistingGame() {
        guard let p = storage.profile, let s = storage.gameState else { return }
        profile = p
        state = s
        decisions = storage.decisions
        // Restore persisted scenario — if none saved, will generate fresh in loadNextScenario
        currentScenario = storage.currentScenario ?? .placeholder
    }

    // MARK: - New Game

    func startNewGame(pitch: String) async {
        isLoading = true
        error = nil
        do {
            let result = try await gemini.generateGenesis(pitch: pitch)
            profile = result.profile
            state = GameState.new
            state.lastPlayedDate = Date()
            currentScenario = result.scenario

            storage.profile = profile
            storage.gameState = state
            storage.decisions = []
            storage.currentScenario = result.scenario   // persist scenario
            decisions = []

            NotificationManager.shared.scheduleDailyReminder()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Load Scenario (called on appear OR after outcome)

    func loadNextScenario() async {
        guard !state.isGameOver else { return }
        // Already have a live scenario — nothing to do
        guard currentScenario.title == DailyScenario.placeholder.title else { return }

        isLoading = true
        error = nil
        do {
            let scenario = try await gemini.generateDailyScenario(profile: profile, state: state)
            currentScenario = scenario
            storage.currentScenario = scenario
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Make Choice

    func makeChoice(_ choice: Decision.ChoiceType) async {
        isLoading = true
        error = nil
        do {
            let (narrative, pmInsight, deltaVal, deltaHealth, deltaTrust) = try await gemini.generateOutcome(
                profile: profile,
                state: state,
                scenario: currentScenario,
                choice: choice
            )

            let newValuation = max(0, state.valuation + deltaVal)
            let newHealth    = clamp(state.productHealth + deltaHealth)
            let newTrust     = clamp(state.teamTrust + deltaTrust)
            let newStreak    = choice == .expert ? state.streak + 1 : max(0, state.streak - 1)

            let decision = Decision(
                day: state.day,
                scenarioTitle: currentScenario.title,
                scenarioContext: currentScenario.crisisContext,
                safeOption: currentScenario.safeOption.label,
                expertOption: currentScenario.expertOption.label,
                chosenOption: choice,
                outcomeNarrative: narrative,
                pmInsight: pmInsight,
                deltaValuation: deltaVal,
                deltaHealth: deltaHealth,
                deltaTrust: deltaTrust,
                streakBefore: state.streak,
                streakAfter: newStreak,
                valuationAfter: newValuation,
                healthAfter: newHealth,
                trustAfter: newTrust
            )
            storage.appendDecision(decision)
            decisions = storage.decisions

            // Update metrics
            state.valuation     = newValuation
            state.productHealth = newHealth
            state.teamTrust     = newTrust
            state.streak        = newStreak
            state.day          += 1
            state.lastPlayedDate = Date()

            // Check end-game
            if state.valuation >= Constants.unicornValuation {
                state.status = .unicornAchieved
            } else if state.productHealth <= 0 || state.teamTrust <= 0 {
                state.status = .failed
            }

            storage.gameState = state

            // Clear current scenario — next one generated after outcome
            storage.currentScenario = nil
            currentScenario = .placeholder

            lastOutcome = OutcomeResult(narrative: narrative, pmInsight: pmInsight, choice: choice)

            if decisions.count % 7 == 0 {
                Task { await refreshArchetype() }
            }
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    // Called by "Next Challenge" button in OutcomeView
    func advanceAfterOutcome() async {
        lastOutcome = nil
        await loadNextScenario()
    }

    private func refreshArchetype() async {
        do {
            let result = try await gemini.updateArchetype(profile: profile, decisions: decisions)
            profile.pmArchetype = result.archetype
            profile.archetypeDescription = result.description
            storage.profile = profile
        } catch {
            print("[GameEngine] Archetype refresh failed: \(error)")
        }
    }

    private func clamp(_ value: Int) -> Int {
        max(Constants.minMetric, min(Constants.maxMetric, value))
    }

    // MARK: - Reset

    func resetGame() {
        storage.resetGame()
        profile = .empty
        state = .new
        decisions = []
        currentScenario = .placeholder
        lastOutcome = nil
    }
}
