// MindGarden — OnboardingView.swift
// Cinematic first-run experience. Runs once on fresh install.
// Teaches the core concept: your emotional state shapes a living ecosystem.

import SwiftUI

// MARK: - Onboarding Controller

struct OnboardingView: View {
    @Binding var isComplete: Bool
    @State private var page: Int = 0
    @State private var animateHero: Bool = false

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            id: 0,
            title: "Your Mind\nIs a Garden",
            subtitle: "Every feeling you have becomes weather. Every session of focus nourishes a plant. Your emotional life, made visible.",
            symbolName: "leaf.fill",
            accentHex: "#6BCB77",
            backgroundHex: "#0D1F0D"
        ),
        OnboardingPage(
            id: 1,
            title: "Log How\nYou Feel",
            subtitle: "Tap the + button any time. Choose a mood, set its intensity. Watch your garden respond — storms roll in, sunlight breaks through.",
            symbolName: "plus.circle.fill",
            accentHex: "#87CEEB",
            backgroundHex: "#0A1520"
        ),
        OnboardingPage(
            id: 2,
            title: "Focus\nNourishes Plants",
            subtitle: "Start a timed focus session. Each minute of deep work waters your plants and grows your tree. Interruptions leave marks — and that's okay.",
            symbolName: "timer",
            accentHex: "#FFD93D",
            backgroundHex: "#1A1400"
        ),
        OnboardingPage(
            id: 3,
            title: "Your Watch\nIs a Window",
            subtitle: "A tiny garden lives on your wrist. Log moods with the Digital Crown. Your heart rate influences the weather in real time.",
            symbolName: "applewatch",
            accentHex: "#C084FC",
            backgroundHex: "#12001F"
        ),
        OnboardingPage(
            id: 4,
            title: "Patterns\nBecome Insights",
            subtitle: "After a few days, your garden starts talking back. Morning vs. evening stress. Weekday storms. Streaks of calm. All revealed.",
            symbolName: "sparkles",
            accentHex: "#FB923C",
            backgroundHex: "#1A0A00"
        ),
        OnboardingPage(
            id: 5,
            title: "Your Garden\nAwaits",
            subtitle: "It starts as a single seed. What it becomes is entirely up to you.",
            symbolName: "sun.max.fill",
            accentHex: "#6BCB77",
            backgroundHex: "#061206"
        ),
    ]

    var body: some View {
        ZStack {
            // Background
            Color(hex: pages[page].backgroundHex)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.8), value: page)

            // Ambient glow
            Circle()
                .fill(Color(hex: pages[page].accentHex).opacity(0.15))
                .frame(width: 400, height: 400)
                .blur(radius: 80)
                .offset(y: -60)
                .animation(.easeInOut(duration: 0.8), value: page)

            VStack(spacing: 0) {
                Spacer()

                // Hero icon
                ZStack {
                    Circle()
                        .fill(Color(hex: pages[page].accentHex).opacity(0.12))
                        .frame(width: 140, height: 140)
                        .scaleEffect(animateHero ? 1.15 : 1.0)
                        .animation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true), value: animateHero)

                    Circle()
                        .stroke(Color(hex: pages[page].accentHex).opacity(0.3), lineWidth: 1.5)
                        .frame(width: 120, height: 120)

                    Image(systemName: pages[page].symbolName)
                        .font(.system(size: 52, weight: .semibold))
                        .foregroundStyle(Color(hex: pages[page].accentHex))
                        .shadow(color: Color(hex: pages[page].accentHex).opacity(0.6), radius: 20)
                }
                .animation(.easeInOut(duration: 0.5), value: page)

                Spacer().frame(height: 48)

                // Text
                VStack(spacing: 16) {
                    Text(pages[page].title)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                        .id("title_\(page)")

                    Text(pages[page].subtitle)
                        .font(.system(size: 16, weight: .regular, design: .rounded))
                        .foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 8)
                        .transition(.opacity)
                        .id("subtitle_\(page)")
                }
                .padding(.horizontal, 36)
                .animation(.easeInOut(duration: 0.45), value: page)

                Spacer()

                // Progress dots
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        Capsule()
                            .fill(i == page
                                  ? Color(hex: pages[page].accentHex)
                                  : Color.white.opacity(0.25))
                            .frame(width: i == page ? 24 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.bottom, 32)

                // CTA button
                Button {
                    if page < pages.count - 1 {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { page += 1 }
                    } else {
                        UserDefaults.standard.set(true, forKey: "mindgarden_onboarding_complete")
                        withAnimation(.easeInOut(duration: 0.5)) { isComplete = true }
                    }
                } label: {
                    Text(page < pages.count - 1 ? "Continue" : "Enter the Garden")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(hex: pages[page].backgroundHex))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color(hex: pages[page].accentHex))
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 32)
                .animation(.easeInOut(duration: 0.3), value: page)

                // Skip
                if page < pages.count - 1 {
                    Button("Skip") {
                        UserDefaults.standard.set(true, forKey: "mindgarden_onboarding_complete")
                        withAnimation { isComplete = true }
                    }
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.top, 16)
                }

                Spacer().frame(height: 48)
            }
        }
        .onAppear { animateHero = true }
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.width < -50 && page < pages.count - 1 {
                        withAnimation(.spring(response: 0.5)) { page += 1 }
                    } else if value.translation.width > 50 && page > 0 {
                        withAnimation(.spring(response: 0.5)) { page -= 1 }
                    }
                }
        )
    }
}

struct OnboardingPage {
    let id: Int
    let title: String
    let subtitle: String
    let symbolName: String
    let accentHex: String
    let backgroundHex: String
}

// MARK: - Onboarding Gate

struct OnboardingGate<Content: View>: View {
    @State private var onboardingComplete: Bool = UserDefaults.standard.bool(forKey: "mindgarden_onboarding_complete")
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        if onboardingComplete {
            content
        } else {
            OnboardingView(isComplete: $onboardingComplete)
                .transition(.opacity)
        }
    }
}
