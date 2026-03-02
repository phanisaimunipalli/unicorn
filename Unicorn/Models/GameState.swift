import Foundation

struct GameState: Codable {
    var day: Int = 1
    var valuation: Double = Constants.startingValuation
    var productHealth: Int = Constants.startingHealth
    var teamTrust: Int = Constants.startingTrust
    var streak: Int = Constants.startingStreak
    var lastPlayedDate: Date?
    var status: GameStatus = .active

    enum GameStatus: String, Codable {
        case active
        case unicornAchieved
        case failed
    }

    var isGameOver: Bool {
        status == .unicornAchieved || status == .failed
    }

    var formattedValuation: String {
        if valuation >= 1_000_000_000 {
            return String(format: "$%.2fB", valuation / 1_000_000_000)
        } else if valuation >= 1_000_000 {
            return String(format: "$%.1fM", valuation / 1_000_000)
        } else if valuation >= 1_000 {
            return String(format: "$%.0fK", valuation / 1_000)
        }
        return String(format: "$%.0f", valuation)
    }

    var unicornProgress: Double {
        min(valuation / Constants.unicornValuation, 1.0)
    }

    static let new = GameState()
}
