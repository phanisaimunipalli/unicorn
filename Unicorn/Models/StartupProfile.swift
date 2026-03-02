import Foundation

struct StartupProfile: Codable {
    var id: String = UUID().uuidString
    var pitch: String
    var startupName: String
    var foundingStory: String
    var pmArchetype: String       // e.g. "The Visionary Architect"
    var archetypeDescription: String
    var createdAt: Date = Date()

    static let empty = StartupProfile(
        pitch: "",
        startupName: "",
        foundingStory: "",
        pmArchetype: "",
        archetypeDescription: ""
    )
}
