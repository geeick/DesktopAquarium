import SwiftUI
import AppKit

@main
@MainActor
struct DesktopAquariumApp: App {
    @StateObject private var aquarium = AquariumManager()
    var body: some Scene {
        MenuBarExtra("Desktop Aquarium", systemImage: "fish") {
            Button("Add Fish") { aquarium.addFish() }
            Button("Remove Fish") { aquarium.removeFish() }
            Divider()
            Button(aquarium.isPaused ? "Resume" : "Pause") { aquarium.togglePause() }
            Button("Reset Aquarium") { aquarium.reset() }
            Divider()
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
    }
}
