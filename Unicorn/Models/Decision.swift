import Foundation

struct Decision: Codable, Identifiable {
    var id: String = UUID().uuidString
    var day: Int
    var scenarioTitle: String
    var scenarioContext: String
    var safeOption: String
    var expertOption: String
    var chosenOption: ChoiceType
    var outcomeNarrative: String
    var pmInsight: String           // the Lenny-grounded wisdom behind the expert choice
    var deltaValuation: Double
    var deltaHealth: Int
    var deltaTrust: Int
    var streakBefore: Int
    var streakAfter: Int
    var valuationAfter: Double
    var healthAfter: Int
    var trustAfter: Int
    var timestamp: Date = Date()

    enum ChoiceType: String, Codable {
        case safe = "safe"
        case expert = "expert"
    }

    var choiceLabel: String {
        chosenOption == .safe ? "Safe Move" : "Expert Insight"
    }

    var wasExpert: Bool { chosenOption == .expert }
}
