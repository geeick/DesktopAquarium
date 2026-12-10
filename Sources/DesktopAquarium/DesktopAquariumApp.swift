import SwiftUI
import AppKit

@main
@MainActor
struct DesktopAquariumApp: App {
    @StateObject private var aquarium = AquariumManager()
    var body: some Scene {
        MenuBarExtra("Desktop Aquarium", systemImage: aquarium.plantingMode ? "leaf.fill" : aquarium.feedingMode ? "fork.knife.circle.fill" : "fish") {
            Text("\(aquarium.population) creatures · \(aquarium.plantCount) plants")
            Button(aquarium.feedingMode ? "Exit Interaction Mode (Esc)" : "Feed (⌥F)") { aquarium.toggleFeedingMode() }
            Button("Plant Mode (⌥P)") { aquarium.quickPlant() }
            Button("Manage Aquarium…") { aquarium.showManagement() }
            Button("Encyclopedia…") { aquarium.showEncyclopedia() }
            Divider()
            Menu("Settings") {
            Menu("Appearance") {
                ForEach([0.75, 1.0, 1.25, 1.5], id: \.self) { scale in
                    Button {
                        aquarium.creatureScale = scale
                    } label: {
                        if aquarium.creatureScale == scale { Label("\(scale.formatted())× size", systemImage: "checkmark") }
                        else { Text("\(scale.formatted())× size") }
                    }
                }
                Toggle("Bioluminescence", isOn: $aquarium.glowEffects)
                Toggle("Simulated Depth", isOn: $aquarium.depthEnabled)
                Toggle("Bubbles and Particles", isOn: $aquarium.atmosphereEnabled)
                Toggle("Living Habitat Effects", isOn: $aquarium.habitatEffects)
            }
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
                Toggle("Sleep at Night", isOn: $aquarium.nightSleep)
                Toggle("Gather Near Dock", isOn: $aquarium.dockGathering)
                Toggle("Schooling", isOn: $aquarium.schooling)
                Toggle("Adapt to Wallpaper", isOn: $aquarium.adaptWallpaper)
                Menu("Projector Display") {
                    Button("None") { aquarium.projectorDisplay = "" }
                    ForEach(aquarium.displayChoices, id: \.self) { id in
                        Button {
                            aquarium.projectorDisplay = id
                        } label: {
                            if aquarium.projectorDisplay == id {
                                Label(aquarium.displayName(id), systemImage: "checkmark")
                            } else {
                                Text(aquarium.displayName(id))
                            }
                        }
                    }
                }
                Button("Send Fish to Projector") { aquarium.sendToProjector() }
                    .disabled(aquarium.projectorDisplay.isEmpty)

                Button("Redistribute Plants") { aquarium.arrangePlants() }
                Button("Spread Plants") { aquarium.spreadPlants() }
            }
            if aquarium.feedingMode && !aquarium.escapeShortcutAvailable { Text("Escape unavailable — use Exit Interaction Mode") }
            Button(aquarium.isPaused ? "Resume" : "Pause") { aquarium.togglePause() }
            Divider()
            Button("Quit") {
                aquarium.stopFeedingMode()
                aquarium.saveAquarium()
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
