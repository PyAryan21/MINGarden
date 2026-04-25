<div align="center">

```
███╗   ███╗██╗███╗   ██╗██████╗  ██████╗  █████╗ ██████╗ ██████╗ ███████╗███╗   ██╗
████╗ ████║██║████╗  ██║██╔══██╗██╔════╝ ██╔══██╗██╔══██╗██╔══██╗██╔════╝████╗  ██║
██╔████╔██║██║██╔██╗ ██║██║  ██║██║  ███╗███████║██████╔╝██║  ██║█████╗  ██╔██╗ ██║
██║╚██╔╝██║██║██║╚██╗██║██║  ██║██║   ██║██╔══██║██╔══██╗██║  ██║██╔══╝  ██║╚██╗██║
██║ ╚═╝ ██║██║██║ ╚████║██████╔╝╚██████╔╝██║  ██║██║  ██║██████╔╝███████╗██║ ╚████║
╚═╝     ╚═╝╚═╝╚═╝  ╚═══╝╚═════╝  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝ ╚══════╝╚═╝  ╚═══╝
```

**Your emotional life, made visible.**

*A living ecosystem that grows with you — across every Apple device you own.*

---

![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%20%7C%20macOS%20%7C%20watchOS-000000?style=for-the-badge&logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5.9-FA7343?style=for-the-badge&logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-Multiplatform-0077FF?style=for-the-badge&logo=swift&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-6BCB77?style=for-the-badge)
![Xcode](https://img.shields.io/badge/Xcode-15.2+-147EFB?style=for-the-badge&logo=xcode&logoColor=white)

</div>

---

## ✦ What Is MindGarden?

MindGarden is a **full Apple ecosystem emotional wellness app** built entirely in SwiftUI. It turns your inner emotional state into a living, breathing garden that responds to your moods in real time.

Log that you feel overwhelmed → storm clouds gather, rain falls, lightning threatens your oak.  
Complete a 25-minute focus session → your sunflowers straighten, a new branch appears.  
Open your wrist → a tiny circular garden reflects everything your phone knows.  

It's not a mood tracker. It's a mirror for your mind.

---

## ✦ The Concept

```
How you feel  ──→  Weather in your garden
Focus sessions  ──→  Plant growth + new branches  
Heart rate spikes  ──→  Storm warnings from your Watch
Streaks of calm  ──→  Ancient trees, blooming lotus
Patterns over time  ──→  Personalized insights from your ecosystem
```

The garden never lies. It doesn't let you ignore how you've been feeling all week.  
The storm is always honest.

---

## ✦ Platform Overview

### 📱 iPhone — The Daily Garden

Your primary interface. A vertical, touch-first world that fits in your pocket.

| Feature | Details |
|---|---|
| **Living Garden Canvas** | 60fps `TimelineView` + `Canvas` particle system for rain, fog, and lightning |
| **8 Mood States** | Serene → Calm → Neutral → Focused → Joyful → Exhausted → Anxious → Overwhelmed |
| **Intensity Slider** | Drag to set how *intensely* you feel it — Crown-simulation via haptic slider |
| **8 Plant Species** | Oak, Lavender, Cherry Blossom, Cactus, Moss, Sunflower, Fern, Lotus — each thrives under specific moods |
| **Weather Particles** | Rain drops with wind angle, fog density layer, lightning bolts, cloud parallax |
| **Focus Sessions** | 5–90 min sessions with live ring progress, interruption tracking, before/after mood delta |
| **CoreHaptics** | 4 precision haptic patterns — gentle ripple, medium pulse, urgent burst, storm sequence |
| **Dynamic Island** | Live Activity with progress arc, mood dot, time remaining — visible without unlocking |
| **Insight Engine** | Pattern detection: morning stress, weekday load, focus improvement, streak milestones |
| **Journal** | Full mood log grouped by day, intensity bars, source badges (phone/watch/widget) |
| **Onboarding** | 6-page cinematic first-run experience with swipe navigation and animated hero icons |

---

### 📲 iPadOS — The Immersive Studio

Built for the larger canvas, split into a purposeful two-panel layout.

| Feature | Details |
|---|---|
| **NavigationSplitView** | Sidebar: live stats, mood grid, insight list, plant roster. Detail: full garden world |
| **Apple Pencil Mode** | Draw your stress as lines → jagged = storm, smooth = calm. Algorithmic angular variance analysis converts strokes to weather intensity |
| **Responsive Layout** | `@Environment(\.horizontalSizeClass)` — compact iPhone layout on compact iPad, split view on regular |
| **Side-by-side Insights** | Read patterns while watching their effect on the garden in real time |

---

### 🖥️ macOS — The Cinematic Desktop

The most expansive version. Designed for depth, not portability.

| Feature | Details |
|---|---|
| **Metal Sky Shader** | Real fragment shader: FBM noise clouds, atmospheric scattering, sun glow, rain streaks, starfield, fog mist |
| **Mouse Parallax** | Cursor position drives multi-layer depth offset across clouds, mountains, and plants |
| **Mountain Silhouettes** | Mac-exclusive distant mountain range with fog rendering |
| **Menu Bar Mini-Garden** | `NSStatusItem` popover: full weather preview + 8-mood quick-log, balance %, streak count |
| **Keyboard Shortcuts** | `⌘F` starts focus, `⌘M` opens mood picker, `⌘I` shows insights |
| **Window Resize Support** | Garden scales gracefully from 900px to ultrawide |
| **Settings Window** | Native macOS `Settings` scene with form-style preferences |

---

### ⌚ Apple Watch — Your Mind in Miniature

The Watch experience is not a mirror of the phone. It's a portal.

| Feature | Details |
|---|---|
| **Circular Micro-Garden** | Mood-tinted sky, growing tree at center, rain particles, balance ring |
| **Digital Crown Intensity** | Scroll to set mood intensity — precise, physical, silent |
| **4-7-8 Breathing** | Animated expanding circle, haptic pacing (inhale/hold/exhale), auto-sends completion to phone |
| **Heart Rate Integration** | Live `HKAnchoredObjectQuery` — spikes above 110bpm trigger storm events on iPhone |
| **WatchConnectivity** | Bidirectional: realtime `sendMessage` when reachable, `updateApplicationContext` fallback |
| **Complications** | All 11 ClockKit families supported — balance %, mood name, streak count |
| **4 Watch Pages** | Micro-garden · Mood logger · Breathing guide · Stats panel |

---

### 🔲 Widgets — Ambient Awareness

Your garden lives on every surface.

| Widget | Families | Details |
|---|---|---|
| **Home Screen** | Small, Medium, Large | Live mood, balance index, streak, weather preview, plant rendering |
| **Lock Screen** | Circular, Rectangular, Inline | Balance arc ring, mood + streak text, one-line summary |
| **StandBy Mode** | Small (fullscreen) | Cinematic dark canvas, glowing leaf icon, star field, mood name |
| **Watch Complication** | All 11 families | Leaf icon, balance %, streak, mood display name |

---

## ✦ Architecture

```
┌─────────────────────────────────────────────────────────┐
│                     USER INPUT                          │
│  iPhone tap · Watch crown · Pencil stroke · HR spike    │
└────────────────────────┬────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────┐
│              EcosystemViewModel (@MainActor)             │
│  • Bridges all engines to platform views                │
│  • Manages focus timer, toast queue, parallax offset    │
└────────┬────────────────┬──────────────────┬────────────┘
         │                │                  │
         ▼                ▼                  ▼
┌─────────────┐  ┌─────────────────┐  ┌──────────────────┐
│ GardenLogic │  │  InsightEngine  │  │  ThemeEngine     │
│             │  │                 │  │                  │
│ • Weather   │  │ • Pattern scan  │  │ • Auto day/night │
│   lerp 60fps│  │ • Streak detect │  │ • Seasonal shift │
│ • Plant grow│  │ • Focus delta   │  │ • Mood accent    │
│ • HR react  │  │ • Confidence %  │  │ • OLED/contrast  │
└─────────────┘  └─────────────────┘  └──────────────────┘
         │                │
         ▼                ▼
┌─────────────────────────────────────────────────────────┐
│                 PersistenceService                       │
│          App Group UserDefaults (shared suite)          │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌───────────┐  │
│  │ iOS App  │ │ Mac App  │ │  Widget  │ │  Watch    │  │
│  └──────────┘ └──────────┘ └──────────┘ └───────────┘  │
└────────────────────────┬────────────────────────────────┘
                         │
         ┌───────────────┼───────────────────┐
         ▼               ▼                   ▼
   WidgetKit       ActivityKit        WatchConnectivity
   (reload all    (Dynamic Island     (sendMessage +
    timelines)     live update)        appContext sync)
```

---

## ✦ Technical Stack

| Layer | Technology | Purpose |
|---|---|---|
| **UI** | SwiftUI (all platforms) | Declarative, cross-platform views |
| **Particles** | `TimelineView` + `Canvas` | 60fps rain, fog, lightning without UIKit |
| **Sky (macOS)** | Metal + `MTKView` | Fragment shader: FBM clouds, scattering, stars |
| **State** | `ObservableObject` + `@MainActor` | Thread-safe UI binding |
| **Reactivity** | Combine `Publisher` + `sink` | Weather interpolation, timer events |
| **Storage** | `UserDefaults` (App Group) | Cross-target shared persistence |
| **Health** | HealthKit `HKAnchoredObjectQuery` | Live heart rate + HRV monitoring |
| **Watch** | WatchConnectivity `WCSession` | Bidirectional realtime sync |
| **Haptics** | CoreHaptics `CHHapticEngine` | Precise mood-driven feedback patterns |
| **Widgets** | WidgetKit `TimelineProvider` | Home, lock screen, StandBy |
| **Live Activity** | ActivityKit `Activity<>` | Dynamic Island focus progress |
| **Complications** | ClockKit `CLKComplicationDataSource` | All 11 watch face families |
| **Pencil** | PencilKit `PKCanvasView` | Stroke-to-stress analysis on iPad |
| **Audio** | AVAudioEngine node graph | Layered ambient soundscape mixing |
| **Accessibility** | `UIAccessibility` + VoiceOver labels | Full A11Y support |

---

## ✦ Project Structure

```
MindGarden/
│
├── Shared/                          # Cross-platform core
│   ├── Models/
│   │   └── EcosystemModels.swift    # All types: MoodState, GardenPlant,
│   │                                #   FocusSession, WeatherState, etc.
│   ├── ViewModels/
│   │   └── EcosystemViewModel.swift # @MainActor bridge for all views
│   ├── Services/
│   │   ├── PersistenceService.swift # App Group storage + WidgetKit reload
│   │   ├── HealthKitService.swift   # Heart rate + HRV monitoring
│   │   ├── ThemeEngine.swift        # Adaptive day/night/seasonal themes
│   │   ├── AudioEngine.swift        # Layered ambient soundscape
│   │   └── AccessibilityService.swift # VoiceOver, Reduce Motion, A11Y
│   ├── GardenLogic.swift            # Simulation engine: weather, plants, growth
│   └── InsightEngine.swift          # Pattern detection + insight generation
│
├── iOS/
│   ├── MindGardenApp.swift          # App entry, WatchSession wiring, HealthKit
│   ├── Views/
│   │   ├── GardenView.swift         # Main garden canvas with particle system
│   │   ├── MoodPickerSheet.swift    # Full mood logging sheet
│   │   ├── SupportingViews.swift    # InsightsView, FocusView, JournalView
│   │   ├── OnboardingView.swift     # Cinematic 6-page first-run experience
│   │   └── iPadView.swift           # Split view + Pencil drawing mode
│   └── Components/
│       └── HapticEngine.swift       # CoreHaptics mood patterns
│   └── DynamicIsland/
│       └── LiveActivityManager.swift # ActivityKit + Dynamic Island views
│
├── macOS/
│   ├── Views/
│   │   └── DesktopWorldView.swift   # Metal sky, parallax, menu bar
│   └── Shaders/
│       └── SkyShader.metal          # Procedural sky fragment shader
│
├── watchOS/
│   ├── Views/
│   │   └── WatchApp.swift           # Micro-garden, mood, breathing, stats
│   ├── Complications/
│   │   └── WatchComplications.swift # All ClockKit families
│   └── Session/
│       └── WatchSessionManager.swift # WCSession phone-side bridge
│
├── WidgetExtension/
│   └── MindGardenWidgets.swift      # Home, lock screen, StandBy widgets
│
└── SETUP.md                         # Xcode config, entitlements, target membership
```

---

## ✦ Data Flow: One Mood Log Entry

```
User taps "Overwhelmed" at intensity 0.85
          │
          ▼
MoodPickerSheet → viewModel.commitMoodSelection()
          │
          ▼
GardenLogic.updateMood(.overwhelmed, intensity: 0.85)
          │
    ┌─────┴──────────────────────────────────────────┐
    │                                                │
    ▼                                                ▼
targetWeather = WeatherState.from(                PersistenceService
  mood: .overwhelmed, intensity: 0.85)              .appendMoodEntry()
  → rainIntensity: 1.0                              .saveState()
  → lightningProb: 0.34                             .saveWidgetCache()
  → sunIntensity: 0.0                                    │
    │                                                    ▼
    ▼                                             WidgetCenter
WeatherInterpolation timer (60fps lerp)            .reloadAllTimelines()
  → CloudCoverage slowly rises                          │
  → Rain particles begin falling                        ▼
  → Lightning view activates               All widgets update within 15min
    │
    ▼
HapticEngine.play(.intense)   →   CHHapticEngine storm pattern fires
    │
    ▼
WatchSessionManager.sendStateToWatch()   →   Watch garden turns dark
    │
    ▼
LiveActivityManager.updateActivity()     →   Dynamic Island shows storm
    │
    ▼
InsightEngine.analyze() (background Task)
  → Detects 3+ consecutive stressed days
  → Generates "Storm Season" insight
  → Adds to persistent insight log
```

---

## ✦ The Plant System

Each of the 8 plant species has a personality:

| Plant | Thrives Under | Struggles In | Visual Character |
|---|---|---|---|
| 🌳 **Oak** | Focused, Neutral | Overwhelmed | Layered canopy, grows branches with each stage |
| 💜 **Lavender** | Calm, Serene | Anxious | Multi-stalk clusters, purple blooms at high intensity |
| 🌸 **Cherry Blossom** | Joyful, Serene | Exhausted | Petal cloud appears at Juvenile stage |
| 🌵 **Cactus** | Anxious, Overwhelmed | Serene | Arms grow at Juvenile+, thrives in storms |
| 🍃 **Moss** | Exhausted, Neutral | Joyful | Spreading ellipse layers, low ground cover |
| 🌻 **Sunflower** | Joyful, Focused | Overwhelmed | Petal ring + dark center appear at Mature |
| 🌿 **Fern** | Calm, Exhausted | Anxious | Curved frond shapes, multiple arching leaves |
| 🪷 **Lotus** | Serene, Overwhelmed | Focused | Pad + petals, paradoxically thrives in storms |

Plants have **wind sway** driven by `weather.windStrength`, **bloom intensity** driven by mood alignment, and **health degradation** during sustained storm conditions.

Growth from Seed → Sprout → Juvenile → Mature → Blooming → Ancient takes real calendar days, with faster progression when the plant's thriving moods are logged consistently.

---

## ✦ The Insight Engine

After just 3–7 days of logging, patterns emerge:

```swift
// Example detections running in the background

"Stress Accumulates By Evening"
  → Mornings avg 0.2 stress, evenings avg 0.7+ for 5+ days
  → Confidence: 88%

"Weekdays Take Their Toll"  
  → Weekday stress 35%+ higher than weekends
  → Confidence: 91%

"Deep Focus Achieved"
  → Last 8 sessions: 87% average completion
  → Confidence: 90%

"21 Days — A New Habit"
  → Streak milestone hit
  → Confidence: 100%

"Focus Sessions Calm You"
  → 78% of sessions: mood improves afterward
  → Confidence: 78%
```

Insights never repeat within 24 hours, are deduped across sessions, and cap at 50 stored. Each carries a confidence score derived from sample size and consistency.

---

## ✦ Getting Started

### Prerequisites

- Xcode 15.2+
- macOS Sonoma 14.0+
- Apple Developer account (for HealthKit + WatchConnectivity entitlements)
- Physical iPhone for HealthKit testing (simulator has limitations)
- Apple Watch for WatchConnectivity (optional but recommended)

### Setup in 5 Steps

**1. Clone and open**
```bash
git clone https://github.com/yourname/MindGarden.git
cd MindGarden
open MindGarden.xcodeproj
```

**2. Create App Group** (all 4 targets)
```
Target → Signing & Capabilities → + → App Groups
Add: group.com.mindgarden.ecosystem
```

**3. Add entitlements** — see `SETUP.md` for exact XML

**4. Add audio assets** (optional — engine degrades gracefully)
```
Drag .m4a files into Resources/Audio/:
  rain_light.m4a, rain_heavy.m4a, thunder.m4a,
  wind_soft.m4a, birds_morning.m4a, crickets_night.m4a,
  water_stream.m4a, leaves_rustle.m4a
```

**5. Build and run**
```
Select "MindGarden (iOS)" scheme → iPhone target → ⌘R
Watch app installs automatically on paired device
```

---

## ✦ Themes

MindGarden ships with 6 built-in themes, auto-selected by time of day + season:

| Theme | Trigger | Character |
|---|---|---|
| **Daylight** | 9am–5pm | Bright blue sky, vivid greens |
| **Spring Blossom** | March–May, dawn | Soft pinks, cherry tones, pastel sky |
| **Autumn Dusk** | September–November, evening | Deep oranges, warm browns, dramatic sky |
| **Winter Frost** | December–February | Muted blues, grey-white, quiet palette |
| **Midnight** | 9pm–11pm | Deep navy, teal accents, moonlit |
| **OLED Black** | Midnight–5am | True black, neon green accent, star-crisp |

Auto-theme can be disabled and any theme pinned manually from Settings.

---

## ✦ Accessibility

MindGarden is built for everyone:

- **VoiceOver**: Every interactive element has a precise `accessibilityLabel`. Garden state announces as: *"MindGarden. Current mood: Calm, peaceful, light breeze in the garden. Balance index: 74 out of 100. Streak: 12 days."*
- **Reduce Motion**: Particle systems, plant sway, and breathing animations are replaced with instant state changes. Essential feedback (focus ring progress, mood commit) always animates.
- **Dynamic Type**: All text uses `scaledFont()` — scales from XS to Accessibility XXXL.
- **High Contrast**: Color meanings are always supported by shape and label, never color alone.
- **Differentiate Without Color**: Plant health shown via text + bar, not color only.

---

## ✦ Privacy

MindGarden is designed with privacy as a first principle:

```
All mood data  →  stays on device (App Group UserDefaults)
Heart rate     →  read-only, never uploaded
Focus sessions →  local only
Insights       →  generated on-device
No analytics   →  zero telemetry, zero tracking
No accounts    →  no sign-in required, ever
No network     →  the app functions completely offline
```

The garden is yours. It never leaves your devices.

---

## ✦ Roadmap

- [ ] **CloudKit sync** — optional iCloud backup for mood log + garden state
- [ ] **Siri Shortcuts** — "Hey Siri, log that I'm feeling calm"
- [ ] **Screen Time API** — correlate app usage patterns with mood
- [ ] **Sleep data integration** — HKCategoryTypeIdentifier.sleepAnalysis
- [ ] **Shared Gardens** — opt-in ecosystem sharing between close friends
- [ ] **Seasonal Events** — special plants that only bloom in December, cherry petals in March
- [ ] **Export** — export mood log as CSV or beautifully formatted PDF

---

## ✦ Swift Student Challenge Notes

MindGarden is structured to meet and exceed the Swift Student Challenge requirements:

| Requirement | Status |
|---|---|
| Interactive app playground experience | ✅ Core iOS experience is fully standalone |
| SwiftUI | ✅ 100% SwiftUI across all platforms |
| Creativity + technical depth | ✅ Metal shaders, particle systems, ML-like pattern detection |
| Works without external dependencies | ✅ Zero third-party packages |
| Smooth, polished experience | ✅ 60fps Canvas, spring animations, haptic feedback |

Watch, Mac, iPad, and widgets are bonus platform integrations that demonstrate ecosystem thinking — a quality that distinguishes submissions at the Distinguished level.

---

## ✦ License

MIT License. See `LICENSE` for details.

---

<div align="center">

*"The garden is not a metaphor for your mind.*  
*It is your mind — just made visible enough to tend."*

**🌿 MindGarden**  
*Built with SwiftUI · Metal · CoreHaptics · HealthKit · WatchConnectivity*

</div>
