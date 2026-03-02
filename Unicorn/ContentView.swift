import SwiftUI

struct ContentView: View {
    @StateObject private var engine = GameEngine.shared
    @State private var showSplash = true

    var body: some View {
        Group {
            if showSplash {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
            } else if engine.profile.pitch.isEmpty {
                OnboardingView(engine: engine)
                    .transition(.opacity)
            } else {
                DailyPivotView(engine: engine)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showSplash)
        .animation(.easeInOut(duration: 0.3), value: engine.profile.pitch.isEmpty)
        .onAppear {
            TranscriptLoader.shared.load()
            engine.bootExistingGame()
        }
    }
}
