import SwiftUI
import AppKit

@main
@MainActor
struct DesktopAquariumApp: App {
    @StateObject private var aquarium = AquariumManager()
    var body: some Scene {
        MenuBarExtra("Desktop Aquarium", systemImage: "fish") {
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
            Toggle("Global Clicks Feed / Scatter", isOn: Binding(get: { aquarium.desktopClicks }, set: { aquarium.setDesktopClicks($0) }))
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
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
    }
}
