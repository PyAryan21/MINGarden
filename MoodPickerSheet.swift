// MindGarden — MoodPickerSheet.swift (iOS)
// Full-featured mood logging sheet with haptic intensity crown simulation (slider)

import SwiftUI

struct MoodPickerSheet: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var hoverMood: MoodState? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient matching selected mood
                LinearGradient(
                    colors: [
                        Color(hex: viewModel.selectedMood.colorHex).opacity(0.3),
                        Color(hex: viewModel.selectedMood.colorHex).opacity(0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: viewModel.selectedMood)

                ScrollView {
                    VStack(spacing: 28) {
                        // Header
                        VStack(spacing: 6) {
                            Text("How are you feeling?")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                            Text("Be honest — your garden reflects your truth")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 8)

                        // Mood Grid
                        MoodGridView(
                            selectedMood: $viewModel.selectedMood,
                            hoverMood: $hoverMood
                        )

                        // Intensity Slider
                        IntensitySliderView(
                            mood: viewModel.selectedMood,
                            intensity: $viewModel.moodIntensity
                        )

                        // Preview
                        MoodPreviewCard(
                            mood: viewModel.selectedMood,
                            intensity: viewModel.moodIntensity
                        )

                        // Notes (optional)
                        MoodNotesField()

                        // Confirm button
                        Button {
                            viewModel.commitMoodSelection()
                            HapticEngine.shared.play(viewModel.selectedMood.hapticPattern)
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "leaf.fill")
                                Text("Plant This Feeling")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(hex: viewModel.selectedMood.colorHex),
                                                Color(hex: viewModel.selectedMood.colorHex).opacity(0.7)
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                            .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Later") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Mood Grid

struct MoodGridView: View {
    @Binding var selectedMood: MoodState
    @Binding var hoverMood: MoodState?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(MoodState.allCases) { mood in
                MoodCell(
                    mood: mood,
                    isSelected: selectedMood == mood
                )
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedMood = mood
                    }
                    HapticEngine.shared.play(.gentle)
                }
            }
        }
        .padding(.horizontal, 24)
    }
}

struct MoodCell: View {
    let mood: MoodState
    let isSelected: Bool

    var icon: String {
        switch mood {
        case .serene:      return "cloud.sun.fill"
        case .calm:        return "wind"
        case .neutral:     return "minus.circle.fill"
        case .anxious:     return "bolt.fill"
        case .overwhelmed: return "hurricane"
        case .joyful:      return "sun.max.fill"
        case .focused:     return "scope"
        case .exhausted:   return "moon.zzz.fill"
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(Color(hex: mood.colorHex).opacity(isSelected ? 1.0 : 0.2))
                    .frame(width: 52, height: 52)
                    .shadow(color: isSelected ? Color(hex: mood.colorHex).opacity(0.5) : .clear, radius: 8)

                Image(systemName: icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(isSelected ? .white : Color(hex: mood.colorHex))
            }
            .scaleEffect(isSelected ? 1.12 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isSelected)

            Text(mood.displayName)
                .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color(hex: mood.colorHex) : .secondary)
        }
    }
}

// MARK: - Intensity Slider

struct IntensitySliderView: View {
    let mood: MoodState
    @Binding var intensity: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Intensity")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Text(intensityLabel)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(hex: mood.colorHex))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(hex: mood.colorHex).opacity(0.15)))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Track
                    Capsule()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 8)

                    // Fill
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: mood.colorHex).opacity(0.5), Color(hex: mood.colorHex)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * intensity, height: 8)
                        .animation(.interactiveSpring(), value: intensity)

                    // Thumb
                    Circle()
                        .fill(.white)
                        .frame(width: 24, height: 24)
                        .shadow(color: Color(hex: mood.colorHex).opacity(0.4), radius: 6)
                        .overlay(
                            Circle()
                                .fill(Color(hex: mood.colorHex))
                                .frame(width: 10, height: 10)
                        )
                        .offset(x: geo.size.width * intensity - 12)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let newVal = max(0, min(1, value.location.x / geo.size.width))
                                    intensity = newVal
                                    HapticEngine.shared.playIntensity(newVal)
                                }
                        )
                        .animation(.interactiveSpring(), value: intensity)
                }
            }
            .frame(height: 24)
        }
        .padding(.horizontal, 24)
    }

    private var intensityLabel: String {
        switch intensity {
        case 0.0..<0.2: return "Barely"
        case 0.2..<0.4: return "Somewhat"
        case 0.4..<0.6: return "Moderately"
        case 0.6..<0.8: return "Quite"
        default:        return "Intensely"
        }
    }
}

// MARK: - Mood Preview Card

struct MoodPreviewCard: View {
    let mood: MoodState
    let intensity: Double

    private var weather: WeatherState { WeatherState.from(mood: mood, intensity: intensity) }

    var previewText: String {
        switch mood {
        case .serene:
            return "Clear skies. Your garden rests in gentle golden light."
        case .calm:
            return "A soft breeze drifts through the ferns. All is still."
        case .neutral:
            return "Overcast but mild. Plants sway quietly."
        case .anxious:
            return "Wind picks up. Clouds gather at the horizon."
        case .overwhelmed:
            return "The storm arrives. Lightning threatens your oak. But roots hold."
        case .joyful:
            return "The sun blazes. Sunflowers turn eagerly upward."
        case .focused:
            return "Morning clarity. Dew on every leaf, every edge sharp."
        case .exhausted:
            return "A dense fog rolls in. The garden rests and so might you."
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: mood.colorHex))
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text("Garden Preview")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                Text(previewText)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(hex: mood.colorHex).opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color(hex: mood.colorHex).opacity(0.25), lineWidth: 1)
                )
        )
        .padding(.horizontal, 24)
        .animation(.easeInOut(duration: 0.4), value: mood)
    }
}

// MARK: - Notes Field

struct MoodNotesField: View {
    @State private var notes: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Add a note (optional)")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)

            TextField("What's on your mind?", text: $notes, axis: .vertical)
                .font(.system(size: 14))
                .lineLimit(3...5)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.secondary.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isFocused ? Color.accentColor.opacity(0.5) : Color.clear, lineWidth: 1)
                        )
                )
                .focused($isFocused)
        }
        .padding(.horizontal, 24)
    }
}
