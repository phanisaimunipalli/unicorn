import SwiftUI

struct SplashView: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var sparkle: Bool = false

    var onFinish: () -> Void

    var body: some View {
        ZStack {
            AnimatedGradientBackground()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.purple.opacity(0.6), .indigo.opacity(0.2)],
                                center: .center,
                                startRadius: 0,
                                endRadius: 60
                            )
                        )
                        .frame(width: 120, height: 120)
                        .blur(radius: sparkle ? 8 : 20)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: sparkle)

                    Text("🦄")
                        .font(.system(size: 72))
                        .scaleEffect(scale)
                        .animation(.spring(response: 0.6, dampingFraction: 0.6), value: scale)
                }

                Text("UNICORN")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, .purple.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .tracking(8)

                Text("Build. Pivot. Dominate.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .tracking(2)
            }
            .opacity(opacity)
        }
        .onAppear {
            withAnimation { opacity = 1; scale = 1 }
            sparkle = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                onFinish()
            }
        }
    }
}
