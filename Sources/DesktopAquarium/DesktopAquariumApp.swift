import SwiftUI
import AppKit

@main
@MainActor
struct DesktopAquariumApp: App {
    @StateObject private var aquarium = AquariumManager()
    var body: some Scene {
        MenuBarExtra("Desktop Aquarium", systemImage: aquarium.feedingMode ? "fork.knife.circle.fill" : "fish") {
            Text("\(aquarium.population) creatures")
            Button("Add Creature") { aquarium.addFish() }
            Button("Remove Creature") { aquarium.removeFish() }
            Divider()
            Button("Feed") { aquarium.feedAtCursor() }
                .keyboardShortcut("f", modifiers: [.command, .shift])
            Button("Scatter") { aquarium.scatterAtCursor() }
            Menu("Swimming Speed (\(aquarium.swimSpeed.formatted())×)") {
                ForEach(AquariumManager.speedOptions, id: \.self) { speed in
                    Button {
                        aquarium.swimSpeed = speed
                    } label: {
                        if aquarium.swimSpeed == speed {
                            Label("\(speed.formatted())×", systemImage: "checkmark")
                        } else {
                            Text("\(speed.formatted())×")
                        }
                    }
                }
            }
            Toggle("Follow Cursor", isOn: $aquarium.followCursor)
            Button(aquarium.feedingMode ? "Exit Feeding Mode (Esc)" : "Enter Feeding Mode (⌥F)") {
                aquarium.toggleFeedingMode()
            }
            if !aquarium.feedingShortcutAvailable {
                Text("Option+F unavailable — use this menu")
            }
            if aquarium.feedingMode && !aquarium.escapeShortcutAvailable {
                Text("Escape unavailable — use Exit Feeding Mode")
            }
            Toggle("Sleep at Night", isOn: $aquarium.nightSleep)
            Toggle("Gather Near Dock", isOn: $aquarium.dockGathering)
            Toggle("Adapt to Wallpaper", isOn: $aquarium.adaptWallpaper)
            Divider()
            Menu("Species Collection (\(aquarium.discovered.count)/\(Species.allCases.count))") {
                ForEach(Species.allCases, id: \.self) { species in
                    Text(aquarium.discovered.contains(species.rawValue) ? "✓ " + species.rawValue.capitalized : "???")
                }
            }
            Button(aquarium.isPaused ? "Resume" : "Pause") { aquarium.togglePause() }
            Button("Reset Aquarium") { aquarium.reset() }
            Divider()
            Button("Quit") {
                aquarium.stopFeedingMode()
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
