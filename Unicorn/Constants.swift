import Foundation

enum Constants {
    // MARK: - Proxy (Gemini key lives on Cloudflare Worker, never in this binary)
    /// Replace with your deployed worker URL after running: cd proxy && npm run deploy
    static let proxyBaseURL = "https://unicorn-proxy.YOUR_SUBDOMAIN.workers.dev"
    static let geminiModel  = "gemini-3-flash-preview"

    /// Shared secret between app and proxy. Must match APP_TOKEN secret on the worker.
    /// Keep this value — you'll paste it when running: wrangler secret put APP_TOKEN
    static let appToken = "59378fd7fa08ba5fba504acab2fb1b5d2ed62c9d3121f621"

    // MARK: - Game Rules
    static let startingValuation: Double = 500_000
    static let unicornValuation: Double  = 1_000_000_000
    static let startingHealth: Int  = 70
    static let startingTrust: Int   = 75
    static let startingStreak: Int  = 0
    static let maxMetric: Int = 100
    static let minMetric: Int = 0

    // MARK: - Local Storage Files
    static let profileFile      = "startup_profile.json"
    static let gameStateFile    = "game_state.json"
    static let decisionsLogFile = "decisions_log.json"
    static let scenarioFile     = "current_scenario.json"

    // MARK: - Transcript Knowledge Base
    static let transcriptExcerptsFile = "lennys_excerpts"

    // MARK: - Notifications
    static let dailyNotificationHour   = 8
    static let dailyNotificationMinute = 0
}
