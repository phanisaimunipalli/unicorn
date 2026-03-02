# Unicorn — Xcode Setup Guide

## Prerequisites
- Xcode 15+
- iOS 17+ target device or simulator
- `xcodegen` installed: `brew install xcodegen`

## Step 1 — Preprocess Transcripts (already done)
The Lenny's Podcast knowledge base has been generated. Verify it exists:
```
Unicorn/Resources/lennys_excerpts.json   ← 465KB, 1038 excerpts
```
To regenerate: `python3 scripts/preprocess_transcripts.py`

## Step 2 — Generate Xcode Project
```bash
cd ~/Documents/iamphanisairam/claude-code/Unicorn
xcodegen generate
```
This creates `Unicorn.xcodeproj`.

## Step 3 — Open in Xcode
```bash
open Unicorn.xcodeproj
```

## Step 4 — Add Your Team ID
In Xcode:
- Select the `Unicorn` target → Signing & Capabilities
- Set your development team

OR edit `project.yml` line:
```yaml
DEVELOPMENT_TEAM: ""  ← paste your Team ID here
```
Then re-run `xcodegen generate`.

## Step 5 — Add lennys_excerpts.json to Bundle
In Xcode, verify that `Resources/lennys_excerpts.json` appears in:
- Target → Build Phases → Copy Bundle Resources

If it's missing, drag it from the file navigator into Copy Bundle Resources.

## Step 6 — Build & Run
Select your simulator or device → ⌘R

## Step 7 — Enable Notifications (on device)
The app will request notification permission on first launch.
This enables the daily 8am startup crisis reminder.

---

## File Structure
```
Unicorn/
├── Unicorn/
│   ├── UnicornApp.swift          ← @main entry
│   ├── ContentView.swift         ← splash → onboarding → game router
│   ├── Constants.swift           ← API key, game rules, file names
│   ├── Models/
│   │   ├── StartupProfile.swift
│   │   ├── GameState.swift
│   │   ├── Decision.swift
│   │   └── DailyScenario.swift
│   ├── Services/
│   │   ├── LocalStorage.swift    ← FileManager JSON r/w
│   │   ├── GeminiService.swift   ← all 4 Gemini API calls
│   │   ├── GameEngine.swift      ← core game logic + @Published state
│   │   ├── NotificationManager.swift
│   │   └── TranscriptLoader.swift
│   ├── Views/
│   │   ├── SplashView.swift
│   │   ├── OnboardingView.swift
│   │   ├── DailyPivotView.swift  ← main game loop
│   │   ├── ChronicleView.swift   ← glassmorphic timeline
│   │   ├── UnicornCardView.swift ← shareable card
│   │   ├── GameOverView.swift
│   │   └── Components/
│   │       ├── GlassCard.swift
│   │       └── MetricPillarView.swift
│   └── Resources/
│       └── lennys_excerpts.json  ← bundled knowledge base
├── scripts/
│   └── preprocess_transcripts.py
├── project.yml                   ← xcodegen config
└── SETUP.md
```

## Local Storage (app Documents directory)
```
Documents/
├── startup_profile.json    ← your startup, archetype
├── game_state.json         ← day, valuation, health, trust, streak
└── decisions_log.json      ← append-only ledger of every choice
```
The full `decisions_log.json` is fed to Gemini every morning as the "Executive Summary".

## Gemini API
- Model: `gemini-3.0-flash`
- Key stored in `Constants.swift` → `geminiAPIKey`
- 4 calls: genesis, daily scenario, outcome, archetype update

## Changing the Gemini Model
If `gemini-3.0-flash` returns a 404, update in `Constants.swift`:
```swift
static let geminiModel = "gemini-2.5-flash"   // fallback
```
