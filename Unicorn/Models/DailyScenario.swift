import Foundation

struct DailyScenario: Codable {
    var day: Int
    var title: String
    var crisisContext: String       // the situation you're facing
    var pmPhilosophy: String        // which PM framework this draws from
    var safeOption: ChoiceOption
    var expertOption: ChoiceOption

    struct ChoiceOption: Codable {
        var label: String           // short action name
        var description: String     // what you'd do
        var hint: String            // brief hint about the trade-off
    }

    static let placeholder = DailyScenario(
        day: 1,
        title: "Loading...",
        crisisContext: "Generating your scenario...",
        pmPhilosophy: "",
        safeOption: ChoiceOption(label: "", description: "", hint: ""),
        expertOption: ChoiceOption(label: "", description: "", hint: "")
    )
}
