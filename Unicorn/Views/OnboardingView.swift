import SwiftUI

struct OnboardingView: View {
    @ObservedObject var engine: GameEngine
    @State private var pitch: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        ZStack {
            AnimatedGradientBackground()

            ScrollView {
                VStack(spacing: 0) {
                    // Hero
                    VStack(spacing: 16) {
                        Text("🦄")
                            .font(.system(size: 72))
                            .padding(.top, 70)

                        Text("UNICORN")
                            .font(.system(size: 38, weight: .black, design: .rounded))
                            .tracking(10)
                            .foregroundStyle(.white)

                        Text("Build a $1B startup.\nOne decision at a time.")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .padding(.bottom, 48)

                    // Input card
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel(text: "YOUR STARTUP PITCH")

                            ZStack(alignment: .topLeading) {
                                if pitch.isEmpty {
                                    Text("e.g. A B2B platform for sustainable construction materials")
                                        .foregroundStyle(Color.white.opacity(0.2))
                                        .font(.system(size: 16))
                                        .padding(.top, 2)
                                }
                                TextEditor(text: $pitch)
                                    .foregroundStyle(.white)
                                    .font(.system(size: 16))
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 90)
                                    .focused($isFocused)
                            }

                            HStack {
                                Spacer()
                                Text("\(pitch.count)/150")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.white.opacity(0.2))
                            }
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color.unicornCard)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(
                                            isFocused ? Color.unicornPurple.opacity(0.6) : Color.white.opacity(0.1),
                                            lineWidth: 1
                                        )
                                )
                        )

                        // Inspiration
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "INSPIRATION")
                                .padding(.leading, 4)

                            ForEach(examples, id: \.self) { example in
                                Button {
                                    pitch = example
                                    isFocused = false
                                } label: {
                                    HStack(spacing: 10) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(Color.unicornPurple.opacity(0.5))
                                            .frame(width: 3, height: 32)

                                        Text(example)
                                            .font(.system(size: 14))
                                            .foregroundStyle(Color.white.opacity(0.55))
                                            .multilineTextAlignment(.leading)

                                        Spacer()
                                    }
                                }
                            }
                        }

                        // CTA
                        Button {
                            isFocused = false
                            Task { await engine.startNewGame(pitch: pitch) }
                        } label: {
                            HStack(spacing: 10) {
                                if engine.isLoading {
                                    ProgressView().tint(.white).scaleEffect(0.85)
                                    Text("Generating your world...")
                                        .font(.system(size: 16, weight: .semibold))
                                } else {
                                    Text("Begin Your Journey")
                                        .font(.system(size: 17, weight: .bold))
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 14, weight: .bold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 58)
                            .background {
                                if pitch.trimmingCharacters(in: .whitespaces).isEmpty || engine.isLoading {
                                    Color.white.opacity(0.08)
                                } else {
                                    LinearGradient(
                                        colors: [Color.unicornPurple, Color(red: 0.3, green: 0.1, blue: 0.9)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                }
                            }
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .shadow(color: Color.unicornPurple.opacity(
                                pitch.trimmingCharacters(in: .whitespaces).isEmpty ? 0 : 0.4
                            ), radius: 16, y: 6)
                        }
                        .disabled(pitch.trimmingCharacters(in: .whitespaces).isEmpty || engine.isLoading)

                        if let error = engine.error {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(Color.unicornRed.opacity(0.9))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 50)
                }
            }
        }
        .onChange(of: pitch) { _, new in
            if new.count > 150 { pitch = String(new.prefix(150)) }
        }
    }

    private let examples = [
        "AI-powered legal contract review for Series A startups",
        "Marketplace connecting freelance engineers with climate tech",
        "Real-time inventory management for independent pharmacies"
    ]
}
