import Foundation

final class GeminiService {
    static let shared = GeminiService()

    /// Proxy URL: POST /api/gemini?model={model}  — key stays on Vercel, never in binary
    private var proxyURL: String {
        "\(Constants.proxyBaseURL)/api/gemini?model=\(Constants.geminiModel)"
    }

    // MARK: - Request / Response Types

    private struct GeminiRequest: Encodable {
        let systemInstruction: SystemInstruction
        let contents: [Content]
        let generationConfig: GenerationConfig

        struct SystemInstruction: Encodable {
            let parts: [Part]
        }
        struct Content: Encodable {
            let role: String
            let parts: [Part]
        }
        struct Part: Encodable {
            let text: String
        }
        struct GenerationConfig: Encodable {
            let temperature: Double
            let maxOutputTokens: Int
            let responseMimeType: String
        }
    }

    private struct GeminiResponse: Decodable {
        let candidates: [Candidate]
        struct Candidate: Decodable {
            let content: Content
            struct Content: Decodable {
                let parts: [Part]
                struct Part: Decodable {
                    let text: String
                }
            }
        }
    }

    // MARK: - Core Caller

    private func call(systemPrompt: String, userPrompt: String, temperature: Double = 0.8, maxTokens: Int = 2048) async throws -> String {
        guard let url = URL(string: proxyURL) else {
            throw GeminiError.invalidURL
        }

        let requestBody = GeminiRequest(
            systemInstruction: .init(parts: [.init(text: systemPrompt)]),
            contents: [.init(role: "user", parts: [.init(text: userPrompt)])],
            generationConfig: .init(temperature: temperature, maxOutputTokens: maxTokens, responseMimeType: "application/json")
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Constants.appToken, forHTTPHeaderField: "X-App-Token")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let body = String(data: data, encoding: .utf8) ?? "no body"
            throw GeminiError.httpError(http.statusCode, body)
        }

        let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let text = geminiResponse.candidates.first?.content.parts.first?.text else {
            throw GeminiError.emptyResponse
        }
        return text
    }

    // MARK: - System Prompt Builder

    private func systemPrompt(transcriptContext: String) -> String {
        """
        You are the narrative engine for UNICORN — a brutal, high-stakes startup simulator.

        You create the lived reality of building a startup: the 2am engineering fires, the investors who ghost you, the competitor who just raised $40M, the engineer who quits three days before launch. Every scenario should feel ripped from the headlines of TechCrunch or a YC batch horror story.

        The player is a real founder/PM. Make them feel the weight of every decision.

        SCENARIO TYPES — rotate through these (don't repeat the same type back-to-back):
        🚨 RUNWAY CRISIS — X months of cash left, burn rate too high, hard choices ahead
        🔥 COMPETITIVE THREAT — A rival just raised, launched, or poached your users
        💼 TALENT DRAMA — Key engineer resigns, toxic hire, culture clash, offer rejected
        🚀 SHIP IT — Product ready? Launch now or polish more? What does the data say?
        💰 INVESTOR DYNAMICS — Term sheet dilemma, board pressure, down round, bridge loan
        📊 METRICS COLLAPSE — DAU dropped 30%, churn spiking, NPS tanking — why?
        ⚡ TECH DEBT — System outage, security breach, scaling crisis, rewrite vs patch
        🎯 PIVOT MOMENT — Market signal says go left, gut says go right
        🏆 ACQUISITION OFFER — Strategic buyout at 3x, but what about the mission?
        🎤 DEMO DAY / BIG PITCH — What story do you tell? Traction vs vision?
        🤝 PARTNERSHIP — Enterprise deal that changes trajectory, but at what cost?
        👥 CO-FOUNDER CONFLICT — Equity fight, vision misalignment, role confusion
        📰 PR CRISIS — TechCrunch article, Twitter pile-on, viral complaint
        🌍 MARKET OPPORTUNITY — Unexpected use case, new segment, platform shift

        PM KNOWLEDGE BASE (Lenny's Podcast — \(transcriptContext.count / 200) experts):
        \(transcriptContext)

        WRITING RULES:
        - Scenarios: vivid, specific, visceral — name real stakes (dollars, people, deadlines)
        - "Play It Safe" = the risk-averse, feature-factory, corporate reflex move
        - "Bold Move" = what Marty Cagan, Shreyas Doshi, Brian Chesky, or a YC partner would do
        - Bold choices should be non-obvious, uncomfortable, but defensible with PM wisdom
        - Outcomes: cinematic, specific — say what actually happened (numbers, reactions, consequences)
        - Reference past decisions by name when relevant — build narrative continuity
        - Metric deltas: valuation ±$500K–$25M per turn, health/trust ±5–20 pts
        - Stage-appropriate tension: early stage = survival, late stage = scale or die
        - Always valid JSON matching the exact schema requested — no markdown fences
        """
    }

    // MARK: - API Calls

    /// 1. Genesis — called once after pitch is entered
    func generateGenesis(pitch: String) async throws -> (profile: StartupProfile, scenario: DailyScenario) {
        let context = TranscriptLoader.shared.relevantContext(keywords: ["founding", "discovery", "problem", "vision", "early stage"], count: 6)
        let system = systemPrompt(transcriptContext: context)

        let prompt = """
        A founder just entered their startup idea: "\(pitch)"

        It's Day 1. They just left their job, have 18 months of runway, and rented a WeWork desk.
        The product doesn't exist yet. The future is terrifying and thrilling.

        Generate their founding story and their very first brutal decision.

        IMPORTANT: The Day 1 crisis should be a REAL early-stage dilemma — e.g. who to hire first, build vs buy, which customer segment to target, whether to build an MVP or do manual work first.

        Respond with ONLY valid JSON (no markdown) matching this schema exactly:
        {
          "startupName": "string (memorable, 1-2 word startup name)",
          "foundingStory": "string (2-3 punchy sentences — who they are, why they quit, what they're building and for whom)",
          "pmArchetype": "string (e.g. 'The Visionary Architect', 'The Data-Driven Operator', 'The Empathy-First Builder')",
          "archetypeDescription": "string (1 sentence — their leadership instinct under pressure)",
          "scenario": {
            "title": "string (dramatic, 4-6 words, e.g. 'The First Hire Gamble')",
            "crisisContext": "string (2-3 sentences — vivid, specific, with real stakes and a ticking clock)",
            "pmPhilosophy": "string (which Lenny's podcast framework this tests, e.g. 'Marty Cagan: Outcome over Output')",
            "safeOption": {
              "label": "string (3-5 words, action-oriented)",
              "description": "string (1-2 sentences — the safe, conventional move)",
              "hint": "string (the hidden cost of playing it safe)"
            },
            "expertOption": {
              "label": "string (3-5 words, action-oriented)",
              "description": "string (1-2 sentences — the bold, counter-intuitive PM move)",
              "hint": "string (why top founders like Chesky or Cagan would choose this)"
            }
          }
        }
        """

        let raw = try await call(systemPrompt: system, userPrompt: prompt)
        let data = try extractJSON(from: raw)
        let parsed = try JSONDecoder().decode(GenesisResponse.self, from: data)

        let profile = StartupProfile(
            pitch: pitch,
            startupName: parsed.startupName,
            foundingStory: parsed.foundingStory,
            pmArchetype: parsed.pmArchetype,
            archetypeDescription: parsed.archetypeDescription
        )
        let scenario = DailyScenario(
            day: 1,
            title: parsed.scenario.title,
            crisisContext: parsed.scenario.crisisContext,
            pmPhilosophy: parsed.scenario.pmPhilosophy,
            safeOption: .init(label: parsed.scenario.safeOption.label,
                              description: parsed.scenario.safeOption.description,
                              hint: parsed.scenario.safeOption.hint),
            expertOption: .init(label: parsed.scenario.expertOption.label,
                                description: parsed.scenario.expertOption.description,
                                hint: parsed.scenario.expertOption.hint)
        )
        return (profile, scenario)
    }

    /// 2. Next Scenario — called after each turn, feeds full local decision log
    func generateDailyScenario(profile: StartupProfile, state: GameState) async throws -> DailyScenario {
        let history = LocalStorage.shared.executiveSummary()
        let recentDecisions = LocalStorage.shared.decisions.suffix(3).map { $0.scenarioTitle }
        let keywords = recentDecisions + [profile.pmArchetype, "pivot", "team", "product", "funding"]
        let context = TranscriptLoader.shared.relevantContext(keywords: keywords, count: 8)
        let system = systemPrompt(transcriptContext: context)

        let stage = startupStage(valuation: state.valuation, day: state.day)
        let urgency = urgencyLevel(health: state.productHealth, trust: state.teamTrust)

        let prompt = """
        STARTUP: \(profile.startupName)
        PITCH: \(profile.pitch)
        FOUNDER ARCHETYPE: \(profile.pmArchetype) — \(profile.archetypeDescription)

        CURRENT STATE (Turn \(state.day)):
        📈 Valuation: \(state.formattedValuation) [\(stage)]
        🛠️ Product Health: \(state.productHealth)/100\(state.productHealth < 30 ? " ⚠️ CRITICAL" : "")
        🤝 Team Trust: \(state.teamTrust)/100\(state.teamTrust < 30 ? " ⚠️ CRITICAL" : "")
        🔥 Bold Streak: \(state.streak) turns
        \(urgency)

        FULL DECISION LOG (the founder's journey so far):
        \(history)

        Generate the next crisis for Turn \(state.day). Requirements:
        1. Pick a DIFFERENT scenario type than the last 2 turns (see types in system prompt)
        2. Make it feel urgent — name specific people, deadlines, dollar amounts, competitor names
        3. If metrics are critical (< 30), the crisis should feel existential
        4. Reference a past decision by name if it logically caused a ripple effect
        5. Scale stakes to the valuation — a $500K company faces different crises than a $50M one

        Respond with ONLY valid JSON (no markdown):
        {
          "title": "string (4-6 dramatic words, e.g. 'The Competitor Just Raised $40M')",
          "crisisContext": "string (2-3 vivid sentences — specific people, numbers, deadline, emotional stakes)",
          "pmPhilosophy": "string (e.g. 'Shreyas Doshi: Influence Without Authority')",
          "safeOption": {
            "label": "string (3-5 words)",
            "description": "string (1-2 sentences — the comfortable, risk-averse move)",
            "hint": "string (the slow death this choice leads to)"
          },
          "expertOption": {
            "label": "string (3-5 words)",
            "description": "string (1-2 sentences — the uncomfortable, high-conviction move)",
            "hint": "string (the Lenny's podcast wisdom behind this choice)"
          }
        }
        """

        let raw = try await call(systemPrompt: system, userPrompt: prompt)
        let data = try extractJSON(from: raw)
        let parsed = try JSONDecoder().decode(ScenarioResponse.self, from: data)

        return DailyScenario(
            day: state.day,
            title: parsed.title,
            crisisContext: parsed.crisisContext,
            pmPhilosophy: parsed.pmPhilosophy,
            safeOption: .init(label: parsed.safeOption.label, description: parsed.safeOption.description, hint: parsed.safeOption.hint),
            expertOption: .init(label: parsed.expertOption.label, description: parsed.expertOption.description, hint: parsed.expertOption.hint)
        )
    }

    /// 3. Outcome — called after player makes a choice
    func generateOutcome(
        profile: StartupProfile,
        state: GameState,
        scenario: DailyScenario,
        choice: Decision.ChoiceType
    ) async throws -> (narrative: String, pmInsight: String, deltaVal: Double, deltaHealth: Int, deltaTrust: Int) {
        let chosenOption = choice == .safe ? scenario.safeOption : scenario.expertOption
        let keywords = [scenario.title, "outcome", "consequence", profile.pmArchetype]
        let context = TranscriptLoader.shared.relevantContext(keywords: keywords, count: 5)
        let system = systemPrompt(transcriptContext: context)

        let prompt = """
        STARTUP: \(profile.startupName) | Turn \(state.day) | \(state.formattedValuation)

        THE CRISIS: \(scenario.title)
        \(scenario.crisisContext)

        THE FOUNDER CHOSE: \(choice == .safe ? "▸ PLAY IT SAFE" : "▸ BOLD MOVE") — "\(chosenOption.label)"
        \(chosenOption.description)

        Now write what actually happened. Be a novelist, not a consultant.
        - Name specific people, reactions, Slack messages, investor calls, user numbers
        - If it was a bold move: show the short-term discomfort AND the long-term signal it worked
        - If it was the safe move: show the comfort of the decision AND the slow cost of avoiding risk
        - Expert moves: higher variance — can unlock big valuation jumps OR backfire dramatically
        - Safe moves: smaller, more predictable impact — short-term comfort, long-term stagnation

        The pmInsight should quote or paraphrase a real framework from Lenny's podcast. Attribute it.

        Respond with ONLY valid JSON (no markdown):
        {
          "narrative": "string (2-3 punchy, cinematic sentences — what happened, who reacted, what changed)",
          "pmInsight": "string (1-2 sentences quoting the PM wisdom — e.g. 'As Marty Cagan says: ...')",
          "deltaValuation": number (dollars — bold moves: ±$1M–$25M, safe moves: ±$200K–$5M),
          "deltaHealth": number (integer -20 to +20),
          "deltaTrust": number (integer -20 to +20)
        }
        """

        let raw = try await call(systemPrompt: system, userPrompt: prompt, temperature: 0.9)
        let data = try extractJSON(from: raw)
        let parsed = try JSONDecoder().decode(OutcomeResponse.self, from: data)

        return (parsed.narrative, parsed.pmInsight, parsed.deltaValuation, parsed.deltaHealth, parsed.deltaTrust)
    }

    /// 4. Archetype Update — called every 7 days
    func updateArchetype(profile: StartupProfile, decisions: [Decision]) async throws -> (archetype: String, description: String) {
        let context = TranscriptLoader.shared.relevantContext(keywords: ["leadership", "archetype", "PM style"], count: 4)
        let system = systemPrompt(transcriptContext: context)

        let expertCount = decisions.filter { $0.wasExpert }.count
        let safeCount = decisions.count - expertCount
        let recentTitles = decisions.suffix(7).map { $0.scenarioTitle }.joined(separator: ", ")

        let prompt = """
        Based on this PM's decision pattern over \(decisions.count) choices:
        - Expert moves: \(expertCount)
        - Safe moves: \(safeCount)
        - Recent scenarios: \(recentTitles)
        - Current archetype: \(profile.pmArchetype)

        Update their PM archetype to reflect their actual behaviour pattern.

        Respond with ONLY this JSON:
        {
          "pmArchetype": "string (e.g. 'The Pragmatic Operator')",
          "archetypeDescription": "string (1 sentence)"
        }
        """

        let raw = try await call(systemPrompt: system, userPrompt: prompt, temperature: 0.7, maxTokens: 512)
        let data = try extractJSON(from: raw)
        let parsed = try JSONDecoder().decode(ArchetypeResponse.self, from: data)
        return (parsed.pmArchetype, parsed.archetypeDescription)
    }

    // MARK: - Stage & Urgency Helpers

    private func startupStage(valuation: Double, day: Int) -> String {
        switch valuation {
        case ..<1_000_000:   return "Pre-Seed · Idea Stage"
        case ..<5_000_000:   return "Seed · Finding PMF"
        case ..<20_000_000:  return "Series A · Early Traction"
        case ..<100_000_000: return "Series B · Scaling"
        case ..<500_000_000: return "Series C · Growth"
        default:             return "Late Stage · Pre-Unicorn"
        }
    }

    private func urgencyLevel(health: Int, trust: Int) -> String {
        var flags: [String] = []
        if health < 30 { flags.append("🚨 PRODUCT ON FIRE — one more bad turn could kill the company") }
        if trust < 30  { flags.append("🚨 TEAM MUTINY RISK — engineers are updating their LinkedIn") }
        if flags.isEmpty { return "" }
        return flags.joined(separator: "\n")
    }

    // MARK: - JSON Extraction Helper

    private func extractJSON(from text: String) throws -> Data {
        // Gemini sometimes wraps JSON in markdown code fences
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") { cleaned = String(cleaned.dropFirst(7)) }
        if cleaned.hasPrefix("```") { cleaned = String(cleaned.dropFirst(3)) }
        if cleaned.hasSuffix("```") { cleaned = String(cleaned.dropLast(3)) }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = cleaned.data(using: .utf8) else { throw GeminiError.parseError }
        return data
    }
}

// MARK: - Decodable Response Types

private struct GenesisResponse: Decodable {
    let startupName: String
    let foundingStory: String
    let pmArchetype: String
    let archetypeDescription: String
    let scenario: ScenarioResponse
}

private struct ScenarioResponse: Decodable {
    let title: String
    let crisisContext: String
    let pmPhilosophy: String
    let safeOption: OptionResponse
    let expertOption: OptionResponse
}

private struct OptionResponse: Decodable {
    let label: String
    let description: String
    let hint: String
}

private struct OutcomeResponse: Decodable {
    let narrative: String
    let pmInsight: String
    let deltaValuation: Double
    let deltaHealth: Int
    let deltaTrust: Int
}

private struct ArchetypeResponse: Decodable {
    let pmArchetype: String
    let archetypeDescription: String
}

// MARK: - Errors

enum GeminiError: LocalizedError {
    case invalidURL
    case httpError(Int, String)
    case emptyResponse
    case parseError

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid Gemini API URL"
        case .httpError(let code, let body): return "Gemini HTTP \(code): \(body)"
        case .emptyResponse: return "Gemini returned empty response"
        case .parseError: return "Failed to parse Gemini JSON response"
        }
    }
}
