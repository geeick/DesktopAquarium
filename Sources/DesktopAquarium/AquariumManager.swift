import AppKit
import SpriteKit
import CoreGraphics
import Combine

@MainActor
final class AquariumManager: ObservableObject {
    @Published private(set) var isPaused = false
    private var windows: [NSWindow] = []
    private var scenes: [AquariumScene] = []
    private var fish: [PixelFish] = []
    private var screenFrames: [CGRect] = []
    private var timer: Timer?
    private var simulationTime: TimeInterval = 0
    private var lastUpdate = ProcessInfo.processInfo.systemUptime

    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
        rebuildScreens()
        reset()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged(_:)), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let tick = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.update() }
        }
        RunLoop.main.add(tick, forMode: .common)
        timer = tick
    }

    @objc private func screensChanged(_ notification: Notification) { rebuildScreens() }

    private func rebuildScreens() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        scenes.removeAll()
        let screens = NSScreen.screens
        screenFrames = screens.map(\.frame)
        for screen in screens {
            let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.setFrame(screen.frame, display: true)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.ignoresMouseEvents = true
            window.hidesOnDeactivate = false
            window.isReleasedWhenClosed = false
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            let view = SKView(frame: CGRect(origin: .zero, size: screen.frame.size))
            view.allowsTransparency = true
            view.wantsLayer = true
            view.layer?.backgroundColor = NSColor.clear.cgColor
            view.preferredFramesPerSecond = 30
            let scene = AquariumScene(screenFrame: screen.frame)
            view.presentScene(scene)
            window.contentView = view
            window.orderFrontRegardless()
            windows.append(window)
            scenes.append(scene)
        }
        for i in fish.indices {
            if !contains(fish[i].position), let frame = screenFrames.first {
                fish[i].position = CGPoint(x: frame.midX, y: frame.midY)
            }
        }
        render()
    }

    private func contains(_ point: CGPoint) -> Bool {
        screenFrames.contains { $0.contains(point) }
    }

    private func update() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(now - lastUpdate, 0.1)
        lastUpdate = now
        guard !isPaused else { return }
        simulationTime += dt
        for i in fish.indices {
            fish[i].turnRate = max(-0.45, min(0.45, fish[i].turnRate + CGFloat.random(in: -0.8...0.8) * CGFloat(dt)))
            fish[i].direction += fish[i].turnRate * CGFloat(dt)
            let angle = fish[i].direction
            let distance = fish[i].speed * CGFloat(dt)
            let next = CGPoint(x: fish[i].position.x + cos(angle) * distance, y: fish[i].position.y + sin(angle) * distance)
            if contains(next) {
                fish[i].position = next
            } else {
                fish[i].direction += .pi + CGFloat.random(in: -0.3...0.3)
            }
        }
        render()
    }

    private func render() {
        for scene in scenes { scene.render(fish: fish, time: simulationTime) }
    }

    func addFish() {
        guard let screen = screenFrames.randomElement() else { return }
        let position = CGPoint(x: CGFloat.random(in: screen.minX..<screen.maxX), y: CGFloat.random(in: screen.minY..<screen.maxY))
        fish.append(PixelFish(position: position))
        render()
    }

    func removeFish() {
        guard !fish.isEmpty else { return }
        fish.removeLast()
        render()
    }

    func togglePause() { isPaused.toggle() }

    func reset() {
        fish.removeAll()
        for _ in 0..<6 { addFish() }
        render()
    }
}
