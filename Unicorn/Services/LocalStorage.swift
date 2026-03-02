import Foundation

final class LocalStorage {
    static let shared = LocalStorage()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = .prettyPrinted
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func fileURL(_ filename: String) -> URL {
        documentsURL.appendingPathComponent(filename)
    }

    // MARK: - Generic Read / Write

    func save<T: Encodable>(_ object: T, to filename: String) {
        do {
            let data = try encoder.encode(object)
            try data.write(to: fileURL(filename), options: .atomic)
        } catch {
            print("[LocalStorage] Save error for \(filename): \(error)")
        }
    }

    func load<T: Decodable>(_ type: T.Type, from filename: String) -> T? {
        let url = fileURL(filename)
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try decoder.decode(type, from: data)
        } catch {
            print("[LocalStorage] Load error for \(filename): \(error)")
            return nil
        }
    }

    func fileExists(_ filename: String) -> Bool {
        FileManager.default.fileExists(atPath: fileURL(filename).path)
    }

    func deleteFile(_ filename: String) {
        try? FileManager.default.removeItem(at: fileURL(filename))
    }

    // MARK: - Typed Accessors

    var profile: StartupProfile? {
        get { load(StartupProfile.self, from: Constants.profileFile) }
        set { if let v = newValue { save(v, to: Constants.profileFile) } }
    }

    var gameState: GameState? {
        get { load(GameState.self, from: Constants.gameStateFile) }
        set { if let v = newValue { save(v, to: Constants.gameStateFile) } }
    }

    var decisions: [Decision] {
        get { load([Decision].self, from: Constants.decisionsLogFile) ?? [] }
        set { save(newValue, to: Constants.decisionsLogFile) }
    }

    func appendDecision(_ decision: Decision) {
        var current = decisions
        current.append(decision)
        decisions = current
    }

    var currentScenario: DailyScenario? {
        get { load(DailyScenario.self, from: Constants.scenarioFile) }
        set {
            if let v = newValue { save(v, to: Constants.scenarioFile) }
            else { deleteFile(Constants.scenarioFile) }
        }
    }

    func hasActiveGame() -> Bool {
        fileExists(Constants.profileFile) && fileExists(Constants.gameStateFile)
    }

    func resetGame() {
        deleteFile(Constants.profileFile)
        deleteFile(Constants.gameStateFile)
        deleteFile(Constants.decisionsLogFile)
        deleteFile(Constants.scenarioFile)
    }

    // MARK: - Decision History for Gemini Context

    /// Formatted executive summary of all decisions for Gemini prompt injection
    func executiveSummary() -> String {
        let decisions = self.decisions
        guard !decisions.isEmpty else { return "No decisions made yet. This is Day 1." }

        var lines: [String] = ["=== STARTUP DECISION HISTORY ==="]
        for d in decisions {
            let choice = d.wasExpert ? "EXPERT move" : "safe move"
            lines.append("""
Day \(d.day) — \(d.scenarioTitle)
  Chose: \(choice) → "\(d.wasExpert ? d.expertOption : d.safeOption)"
  Outcome: \(d.outcomeNarrative)
  Metrics after: Valuation \(formatVal(d.valuationAfter)), Health \(d.healthAfter)/100, Trust \(d.trustAfter)/100, Streak \(d.streakAfter)
""")
        }
        return lines.joined(separator: "\n")
    }

    private func formatVal(_ v: Double) -> String {
        if v >= 1_000_000_000 { return String(format: "$%.2fB", v / 1_000_000_000) }
        if v >= 1_000_000 { return String(format: "$%.1fM", v / 1_000_000) }
        return String(format: "$%.0fK", v / 1_000)
    }
}
