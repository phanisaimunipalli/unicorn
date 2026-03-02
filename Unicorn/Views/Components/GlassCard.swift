import SwiftUI

// MARK: - Color System

extension Color {
    static let unicornBg     = Color(red: 0.05, green: 0.04, blue: 0.09)
    static let unicornSurface = Color(red: 0.10, green: 0.09, blue: 0.16)
    static let unicornCard   = Color(red: 0.14, green: 0.12, blue: 0.22)
    static let unicornPurple = Color(red: 0.49, green: 0.23, blue: 0.93)
    static let unicornTeal   = Color(red: 0.05, green: 0.72, blue: 0.84)
    static let unicornGold   = Color(red: 0.96, green: 0.62, blue: 0.04)
    static let unicornGreen  = Color(red: 0.06, green: 0.73, blue: 0.51)
    static let unicornRed    = Color(red: 0.94, green: 0.27, blue: 0.27)
}

// MARK: - Static Dark Background (main game)

struct DarkBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.06, green: 0.05, blue: 0.12),
                Color(red: 0.03, green: 0.03, blue: 0.06)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

// MARK: - Animated Gradient (splash / onboarding only)

struct AnimatedGradientBackground: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            Color.unicornBg.ignoresSafeArea()

            Circle()
                .fill(RadialGradient(colors: [.unicornPurple.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 320))
                .frame(width: 580, height: 580)
                .offset(x: animate ? -70 : 70, y: animate ? -130 : 30)
                .animation(.easeInOut(duration: 7).repeatForever(autoreverses: true), value: animate)

            Circle()
                .fill(RadialGradient(colors: [.unicornTeal.opacity(0.3), .clear], center: .center, startRadius: 0, endRadius: 260))
                .frame(width: 420, height: 420)
                .offset(x: animate ? 110 : -50, y: animate ? 160 : -90)
                .animation(.easeInOut(duration: 9).repeatForever(autoreverses: true), value: animate)
        }
        .onAppear { animate = true }
    }
}

// MARK: - Glass Card

struct GlassCard<Content: View>: View {
    let content: Content
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 20
    var borderOpacity: Double = 0.12

    init(cornerRadius: CGFloat = 20, padding: CGFloat = 20, borderOpacity: Double = 0.12, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.borderOpacity = borderOpacity
    }

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.unicornCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(Color.white.opacity(borderOpacity), lineWidth: 1)
                    )
            )
    }
}

// MARK: - Section Label

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(2.5)
            .foregroundStyle(Color.white.opacity(0.35))
    }
}

// MARK: - Animated Counter

struct AnimatedCounter: View {
    let value: String

    var body: some View {
        Text(value)
            .contentTransition(.numericText())
            .animation(.spring(response: 0.4), value: value)
    }
}

// MARK: - Divider

struct UnicornDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.07))
            .frame(height: 1)
    }
}
