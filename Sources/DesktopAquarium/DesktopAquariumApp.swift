import SwiftUI
import AppKit

@main
@MainActor
struct DesktopAquariumApp: App {
    @StateObject private var aquarium = AquariumManager()
    var body: some Scene {
        MenuBarExtra("Desktop Aquarium", systemImage: aquarium.plantingMode ? "leaf.fill" : aquarium.feedingMode ? "fork.knife.circle.fill" : "fish") {
            Text("\(aquarium.population) creatures")
            Button("Plant Mode (⌥P)") { aquarium.quickPlant() }
            Button("Manage Aquarium…") { aquarium.showManagement() }
            Button("Add Creature") { aquarium.addFish() }
            Menu("Add Specific Species") {
                ForEach(Species.allCases.filter { !$0.rare }, id: \.self) { species in
                    Button(species.rawValue.capitalized) { aquarium.addSpecies(species) }
                }
            }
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
            }
            Button("Remove Creature") { aquarium.removeFish() }
            Menu("Habitat") {
                Button("Add Crab") { aquarium.addCrab() }
                Button("Add Snail") { aquarium.addSnail() }
                Menu("Plant Yourself (\(aquarium.plantCount)/16)") {
                    Button("Green Kelp") { aquarium.startPlanting(0) }
                    Button("Glowing Seaweed") { aquarium.startPlanting(1) }
                    Button("Glowing Purple Coral") { aquarium.startPlanting(2) }
                    Button("Pink Coral") { aquarium.startPlanting(3) }
                }.disabled(aquarium.plantCount >= 16)
                Button("Spread Plants") { aquarium.spreadPlants() }
                Button("Redistribute Plants") { aquarium.arrangePlants() }
                Button("Ensure Glowing Jellyfish") { aquarium.ensureJellyfish() }
                Toggle("Natural Plant Spread", isOn: $aquarium.plantSpread)
                Button("Manage Plants and Growth…") { aquarium.showManagement() }
                Button("Remove Last Plant") { aquarium.removePlant() }
                Toggle("Schooling", isOn: $aquarium.schooling)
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
            }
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
            Button(aquarium.plantingMode ? "Exit Planting Mode (Esc)" : aquarium.feedingMode ? "Exit Feeding Mode (Esc)" : "Enter Feeding Mode (⌥F)") {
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
            Button("Open Encyclopedia") { aquarium.showEncyclopedia() }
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
                aquarium.saveAquarium()
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
