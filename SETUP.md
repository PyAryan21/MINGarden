# MindGarden — Project Setup Guide
# Professional Apple Ecosystem App
# Swift Student Challenge — Distinguished Level

## Xcode Project Configuration

### 1. Create the Project

```
File → New → Project → Multiplatform → App
Product Name: MindGarden
Organization Identifier: com.yourname.mindgarden
Include Tests: Yes
```

Targets created automatically:
- `MindGarden (iOS)`
- `MindGarden (macOS)`

Additional targets to add:
- `MindGarden WatchApp` (watchOS App)
- `MindGarden WatchApp Extension` (watchOS Extension)  
- `MindGarden Widgets` (Widget Extension)
- `MindGarden LiveActivity` (included in Widget target)

---

### 2. App Group Setup (CRITICAL for shared storage)

All targets must share the App Group: `group.com.mindgarden.ecosystem`

For each target (iOS, macOS, watchOS, Widget):
1. Select target → Signing & Capabilities
2. Click `+` → App Groups
3. Add: `group.com.mindgarden.ecosystem`

---

### 3. Info.plist Entries

#### iOS Target (Info.plist)
```xml
<!-- HealthKit -->
<key>NSHealthShareUsageDescription</key>
<string>MindGarden uses your heart rate to detect stress spikes and correlate them with your mood patterns.</string>

<!-- Watch Connectivity -->
<key>WKWatchOnly</key>
<false/>

<!-- Background Modes -->
<key>UIBackgroundModes</key>
<array>
    <string>processing</string>
    <string>background-processing</string>
</array>

<!-- StandBy support -->
<key>UISupportsFullScreenOnMac</key>
<false/>
```

#### watchOS Target (Info.plist)
```xml
<key>NSHealthShareUsageDescription</key>
<string>MindGarden monitors your heart rate on Apple Watch to detect stress and send updates to your garden.</string>
```

---

### 4. Entitlements

#### iOS.entitlements
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.com.mindgarden.ecosystem</string>
    </array>
    <key>com.apple.developer.healthkit</key>
    <true/>
    <key>com.apple.developer.healthkit.access</key>
    <array>
        <string>health-records</string>
    </array>
</dict>
</plist>
```

#### macOS.entitlements
```xml
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.com.mindgarden.ecosystem</string>
    </array>
    <key>com.apple.security.network.client</key>
    <false/>
</dict>
</plist>
```

#### watchOS.entitlements
```xml
<plist version="1.0">
<dict>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.com.mindgarden.ecosystem</string>
    </array>
    <key>com.apple.developer.healthkit</key>
    <true/>
</dict>
</plist>
```

---

### 5. File Membership (Shared/ folder)

Add these files to ALL relevant targets:

| File | iOS | macOS | watchOS | Widget |
|------|-----|-------|---------|--------|
| EcosystemModels.swift | ✅ | ✅ | ✅ | ✅ |
| PersistenceService.swift | ✅ | ✅ | ✅ | ✅ |
| GardenLogic.swift | ✅ | ✅ | ✅ | — |
| InsightEngine.swift | ✅ | ✅ | — | — |
| EcosystemViewModel.swift | ✅ | ✅ | — | — |
| HealthKitService.swift | ✅ | — | ✅ | — |

Right-click each file → Show File Inspector → Target Membership

---

### 6. Package Dependencies

In Xcode → File → Add Package Dependencies:

(None required — all Apple frameworks used)

Frameworks to link per target:

**iOS:**
- SwiftUI, Combine
- HealthKit
- WatchConnectivity
- CoreHaptics
- ActivityKit (iOS 16.1+)
- WidgetKit

**macOS:**
- SwiftUI, Combine
- MetalKit, Metal
- AppKit

**watchOS:**
- WatchKit
- SwiftUI
- HealthKit
- WatchConnectivity
- ClockKit

**Widget Extension:**
- WidgetKit
- SwiftUI

---

### 7. Build Scheme Setup

Create a scheme called "MindGarden — Full" that builds:
1. iOS app
2. macOS app  
3. watchOS app (attached to iOS)
4. Widget extension (attached to iOS)

---

### 8. Watch Pairing

When testing with a physical Apple Watch:
1. Open Xcode
2. Select iPhone scheme
3. Run — the watch app will install automatically
4. Test WatchConnectivity by logging a mood on watch → verify garden updates on phone

---

### 9. Deployment Targets

| Platform | Minimum Version | Reason |
|----------|----------------|--------|
| iOS | 17.0 | StandBy widgets, ActivityKit, Charts |
| macOS | 14.0 | Full SwiftUI, Metal shaders |
| watchOS | 10.0 | Latest complication API |

---

### 10. Swift Student Challenge Notes

The challenge requires a "playground experience" — for submission:

1. **Primary submission**: iOS app (SwiftUI, runs standalone)
2. **Watch integration**: Bonus — functions without watch
3. **Mac version**: Additional platform — not required but impressive
4. **Widget**: Works immediately after install

The entire core experience (garden, mood logging, focus, insights) 
works on iPhone alone. Watch, Mac, and widgets are ecosystem enhancements.

---

### 11. Project File Structure

```
MindGarden.xcodeproj
├── Shared/
│   ├── Models/
│   │   └── EcosystemModels.swift          ← All targets
│   ├── ViewModels/
│   │   └── EcosystemViewModel.swift       ← iOS + macOS
│   ├── Services/
│   │   ├── PersistenceService.swift       ← All targets
│   │   └── HealthKitService.swift         ← iOS + watchOS
│   ├── GardenLogic.swift                  ← iOS + macOS
│   └── InsightEngine.swift                ← iOS + macOS
├── iOS/
│   ├── MindGardenApp.swift
│   ├── Views/
│   │   ├── GardenView.swift
│   │   ├── MoodPickerSheet.swift
│   │   └── SupportingViews.swift
│   ├── Components/
│   │   └── HapticEngine.swift
│   └── DynamicIsland/
│       └── LiveActivityManager.swift
├── macOS/
│   ├── Views/
│   │   └── DesktopWorldView.swift
│   └── Shaders/
│       └── SkyShader.metal
├── watchOS/
│   ├── Views/
│   │   └── WatchApp.swift
│   ├── Complications/
│   │   └── WatchComplications.swift
│   └── Session/
│       └── WatchSessionManager.swift
└── WidgetExtension/
    └── MindGardenWidgets.swift
```

---

### 12. Key Design Decisions

**Why App Group UserDefaults over CloudKit?**
- Offline-first: no network required
- Instant sync between app and widget
- Lower complexity for competition submission
- CloudKit can be layered on top trivially

**Why SwiftUI Canvas + TimelineView for particles?**
- 60fps without UIKit overhead
- Declarative state-driven weather
- Works on all three platforms identically

**Why Metal for sky on macOS but SwiftUI gradients on iOS?**
- Metal gives cinematic quality on Mac's large screen
- iOS SwiftUI gradients sufficient at phone scale
- Demonstrates platform-awareness

**Why WatchConnectivity sendMessage vs updateApplicationContext?**
- sendMessage: realtime mood/HR events (when reachable)
- updateApplicationContext: background state sync (when unreachable)
- Both used for reliability

---

## Architecture Summary

```
User Input (mood, focus, HR)
    ↓
EcosystemViewModel (MainActor)
    ↓
GardenLogic (simulation engine)
    ├── WeatherState (interpolated)
    ├── PlantGrowth (hourly cycle)
    └── InsightEngine (async analysis)
        ↓
PersistenceService (App Group)
    ├── iPhone → Watch (WatchConnectivity)
    ├── iPhone → Widget (WidgetKit timeline)
    └── iPhone → Dynamic Island (ActivityKit)
```

This is a genuine production-ready architecture.
