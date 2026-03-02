import Foundation

/// Loads the preprocessed Lenny's Podcast knowledge base and returns
/// relevant excerpts to inject into Gemini prompts.
final class TranscriptLoader {
    static let shared = TranscriptLoader()

    struct ExcerptEntry: Codable {
        let speaker: String
        let topic: String
        let insight: String
    }

    private var excerpts: [ExcerptEntry] = []

    func load() {
        guard let url = Bundle.main.url(forResource: Constants.transcriptExcerptsFile, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            print("[TranscriptLoader] lennys_excerpts.json not found in bundle — run preprocess_transcripts.py first")
            return
        }
        do {
            excerpts = try JSONDecoder().decode([ExcerptEntry].self, from: data)
            print("[TranscriptLoader] Loaded \(excerpts.count) Lenny excerpts")
        } catch {
            print("[TranscriptLoader] Decode error: \(error)")
        }
    }

    /// Returns a curated block of PM wisdom (~2-3KB) for the Gemini prompt.
    /// Shuffles and picks up to `count` excerpts, biased toward the given keywords.
    func relevantContext(keywords: [String] = [], count: Int = 8) -> String {
        guard !excerpts.isEmpty else {
            return "[Lenny's knowledge base not loaded]"
        }

        let lowered = keywords.map { $0.lowercased() }

        // Score excerpts by keyword relevance
        let scored: [(ExcerptEntry, Int)] = excerpts.map { entry in
            let text = (entry.topic + " " + entry.insight).lowercased()
            let score = lowered.reduce(0) { acc, kw in acc + (text.contains(kw) ? 1 : 0) }
            return (entry, score)
        }

        let sorted = scored.sorted { $0.1 > $1.1 }
        let top = Array(sorted.prefix(count).map { $0.0 })

        return top.map { e in
            "[\(e.speaker) on \(e.topic)]: \(e.insight)"
        }.joined(separator: "\n\n")
    }
}
