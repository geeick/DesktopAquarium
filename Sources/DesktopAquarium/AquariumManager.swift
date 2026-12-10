import AppKit
import CoreGraphics
import CoreImage
import Combine
import SwiftUI
import QuartzCore

@MainActor
final class AquariumManager: ObservableObject {
    @Published private(set) var isPaused = false
    @Published private(set) var discovered: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "species") ?? [])
    @Published private(set) var population = 0
    @Published var followCursor = true
    @Published private(set) var feedingMode = false
    @Published private(set) var plantingMode = false
    private var selectedPlantStyle = 0
    private var removePlantMode = false
    private var atmosphere: [AquariumParticle] = []
    private var atmosphereWindows: [UUID: NSWindow] = [:]
    private var lastAtmosphere = 0.0
    private var lastBubble = 0.0
    private var habitatWindows: [String: NSWindow] = [:]
    private var schoolWindow: NSWindow?
    private var schoolStart: Double = -100
    private var schoolFrame: CGRect = .zero
    private var lastHabitatTick = -1.0
    private var parallax = CGPoint.zero
    @Published var parallaxStrength: Double = UserDefaults.standard.object(forKey: "parallaxStrength") as? Double ?? 0.5 {
        didSet { UserDefaults.standard.set(parallaxStrength, forKey: "parallaxStrength"); render(); refreshPlants() }
    }
    private func cameraOffset(_ z: CGFloat) -> CGPoint {
        guard depthEnabled, !feedingMode else { return .zero }
        let strength = CGFloat(max(0, min(1.5, parallaxStrength)))
        // Far layers barely move; nearer layers travel against the virtual camera.
        let amount = (0.12 + 0.88 * z * z) * strength
        return CGPoint(x: -parallax.x * 22 * amount, y: -parallax.y * 10 * amount)
    }
    private func moveGardenForCamera() {
        for plant in plants {
            guard let i = displayIDs.firstIndex(of: plant.display), frames.indices.contains(i),
                  let w = plantWindows[plant.id] else { continue }
            let frame = frames[i]
            let z = CGFloat(depth(plant.id)) / 2
            let offset = cameraOffset(z)
            let x = frame.minX + frame.width * plant.fraction + offset.x
            w.setFrameOrigin(CGPoint(x: min(frame.maxX - 20, max(frame.minX - 220, x - 120)), y: plantRoot(i)))
            if let rock = habitatWindows[plant.id.uuidString] {
                rock.setFrameOrigin(CGPoint(x: max(frame.minX, min(frame.maxX - 112, x - 56)), y: plantRoot(i)))
            }
        }
    }
    private var renderMouse = CGPoint.zero
    private var nextSchool = 20.0
    @Published var habitatEffects = UserDefaults.standard.object(forKey: "habitatEffects") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(habitatEffects, forKey: "habitatEffects")
            if !habitatEffects { clearHabitat() }
            refreshPlants()
        }
    }
    private func swimmingDepth(_ f: PixelFish) -> CGFloat {
        guard depthEnabled else { return 0.5 }
        if f.species.crawler || f.eggUntil != nil { return 0.55 }
        let phase = Double(f.id.uuid.0) / 255 * 2 * Double.pi
        return CGFloat(0.5 + 0.48 * sin(time * 0.045 + phase))
    }
    private func clearHabitat() {
        habitatWindows.values.forEach { $0.orderOut(nil) }
        habitatWindows.removeAll()
        schoolWindow?.orderOut(nil)
        schoolWindow = nil
    }
    private func updateHabitat() {
        guard habitatEffects, time - lastHabitatTick >= 0.25 else { return }
        lastHabitatTick = time
        for plant in plants {
            if let view = plantWindows[plant.id]?.contentView as? PlantView {
                let phase = Double(plant.id.uuid.1) / 255 * 6.28
                view.sway = Int((sin(time * 0.65 + phase) * 2).rounded())
            }
        }
        if time >= nextSchool && schoolWindow == nil, let screen = NSScreen.screens.randomElement() {
            schoolFrame = screen.visibleFrame
            schoolStart = time
            nextSchool = time + Double.random(in: 45...90)
            let w = makeWindow(size: 140)
            w.setContentSize(CGSize(width: 140, height: 64))
            w.contentView = DistantSchoolView(frame: CGRect(x: 0, y: 0, width: 140, height: 64))
            w.level = aquariumLevel(0)
            w.alphaValue = 0.22
            w.setFrameOrigin(CGPoint(x: schoolFrame.minX - 140, y: schoolFrame.midY))
            schoolWindow = w
            w.orderFrontRegardless()
        }
        if let w = schoolWindow {
            let x = schoolFrame.minX - 140 + CGFloat(time - schoolStart) * 34
            if x > schoolFrame.maxX {
                w.orderOut(nil)
                schoolWindow = nil
            } else {
                w.setFrameOrigin(CGPoint(x: x + cameraOffset(0.05).x, y: schoolFrame.midY + CGFloat(sin(time * 0.3) * 18) + cameraOffset(0.05).y))
            }
        }
    }
    private func refreshHabitat() {
        guard habitatEffects else { clearHabitat(); return }
        var valid = Set<String>()
        for i in frames.indices {
            let frame = frames[i]
            let local = plants.filter { $0.display == displayIDs[i] }
            // At most three small terrain clusters per display; never relocate manual plants.
            let anchors = local.sorted { $0.fraction < $1.fraction }
            let chosen = anchors.count > 2 ? [anchors[0], anchors[anchors.count / 2], anchors[anchors.count - 1]] : anchors
            for plant in chosen {
                let key = plant.id.uuidString
                valid.insert(key)
                let w: NSWindow
                if let old = habitatWindows[key] { w = old }
                else {
                    w = makeWindow(size: 112)
                    w.setContentSize(CGSize(width: 112, height: 36))
                    w.contentView = SeabedView(frame: CGRect(x: 0, y: 0, width: 112, height: 36))
                    w.level = aquariumLevel(3)
                    habitatWindows[key] = w
                    w.orderFrontRegardless()
                }
                let x = frame.minX + frame.width * plant.fraction
                w.setFrameOrigin(CGPoint(x: max(frame.minX, min(frame.maxX - 112, x - 56)), y: plantRoot(i)))
            }
        }
        for key in Array(habitatWindows.keys) where !valid.contains(key) {
            habitatWindows.removeValue(forKey: key)?.orderOut(nil)
        }
    }
    @Published var depthEnabled = UserDefaults.standard.object(forKey: "depthEnabled") as? Bool ?? true {
        didSet { UserDefaults.standard.set(depthEnabled, forKey: "depthEnabled"); refreshPlants(); render() }
    }
    @Published var atmosphereEnabled = UserDefaults.standard.object(forKey: "atmosphereEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(atmosphereEnabled, forKey: "atmosphereEnabled")
            if !atmosphereEnabled { clearAtmosphere() }
        }
    }
    private func depth(_ id: UUID) -> Int {
        guard depthEnabled else { return 1 }
        let n = Int(id.uuid.0) % 10
        return n < 3 ? 0 : n < 8 ? 1 : 2
    }
    private func aquariumLevel(_ offset: Int) -> NSWindow.Level {
        NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 8 + offset)
    }
    private func clearAtmosphere() {
        atmosphereWindows.values.forEach { $0.orderOut(nil) }
        atmosphereWindows.removeAll()
        atmosphere.removeAll()
    }
    private func updateAtmosphere() {
        guard atmosphereEnabled else { return }
        let dt = time - lastAtmosphere
        guard dt >= 0.1 else { return }
        lastAtmosphere = time
        if time - lastBubble >= 1.8 && atmosphere.count < 12 {
            lastBubble = time
            var origin: CGPoint?
            if Bool.random(), let plant = plants.randomElement(), let i = displayIDs.firstIndex(of: plant.display), i < frames.count {
                origin = CGPoint(x: frames[i].minX + frames[i].width * plant.fraction, y: plantRoot(i) + 18)
            } else if let creature = fish.filter({ $0.eggUntil == nil }).randomElement() {
                origin = creature.position
            }
            if let origin = origin {
                let particle = AquariumParticle(position: origin, bubble: true, born: time)
                atmosphere.append(particle)
            }
            if atmosphere.count < 12, let frame = frames.randomElement() {
                atmosphere.append(AquariumParticle(position: CGPoint(x: CGFloat.random(in: frame.minX..<frame.maxX), y: CGFloat.random(in: frame.minY..<frame.maxY)), bubble: false, born: time))
            }
        }
        for i in atmosphere.indices {
            atmosphere[i].position.y += CGFloat(min(dt, 0.25)) * (atmosphere[i].bubble ? 20 : 3)
            atmosphere[i].position.x += CGFloat(sin(time * 0.8 + atmosphere[i].phase) * min(dt, 0.25) * 5)
        }
        atmosphere.removeAll { time - $0.born > ($0.bubble ? 9 : 16) || !contains($0.position) }
        let ids = Set(atmosphere.map(\.id))
        for id in Array(atmosphereWindows.keys) where !ids.contains(id) {
            atmosphereWindows.removeValue(forKey: id)?.orderOut(nil)
        }
        for particle in atmosphere {
            let w: NSWindow
            if let existing = atmosphereWindows[particle.id] { w = existing }
            else {
                w = makeWindow(size: 12)
                w.contentView = AquariumParticleView(bubble: particle.bubble)
                w.level = aquariumLevel(particle.bubble ? 4 : 0)
                atmosphereWindows[particle.id] = w
                w.orderFrontRegardless()
            }
            w.alphaValue = CGFloat(max(0, min(1, (particle.bubble ? 9 : 16) - (time - particle.born)))) * (particle.bubble ? 0.65 : 0.32)
            w.setFrameOrigin(CGPoint(x: particle.position.x - 6, y: particle.position.y - 6))
        }
    }
    @Published private(set) var feedingShortcutAvailable = false
    @Published private(set) var escapeShortcutAvailable = false
    private var feedingPanels: [NSPanel] = []
    private var feedingTimeout: Timer?
    private var hotKeys: FeedingHotKeys?
    @Published var nightSleep = true
    static let speedOptions: [Double] = [0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4]
    @Published var swimSpeed: Double = {
        let saved = UserDefaults.standard.object(forKey: "swimSpeed") as? Double ?? 2
        return speedOptions.contains(saved) ? saved : 2
    }() {
        didSet { UserDefaults.standard.set(swimSpeed, forKey: "swimSpeed") }
    }
    @Published var dockGathering = true
    @Published var adaptWallpaper = true
    private var fish: [PixelFish] = []
    private var plants: [AquaticPlant] = []
    private var plantWindows: [UUID: NSWindow] = [:]
    private var events: [String] = []
    private var lastSave = 0.0
    private var lastPlantRefresh = -60.0
    private var encyclopediaWindow: NSWindow?
    private var managementWindow: NSWindow?
    @Published private(set) var speciesCounts: [Species: Int] = [:]
    @Published private(set) var plantDetails: [AquaticPlant] = []
    @Published var naturalPopulation = UserDefaults.standard.object(forKey: "naturalPopulation") as? Bool ?? true {
        didSet { UserDefaults.standard.set(naturalPopulation, forKey: "naturalPopulation") }
    }
    @Published private(set) var plantGrowthRate: Double = UserDefaults.standard.object(forKey: "plantGrowthRate") as? Double ?? 60
    @Published var schooling = true
    @Published var creatureScale: Double = UserDefaults.standard.object(forKey: "creatureScale") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(creatureScale, forKey: "creatureScale"); render() }
    }
    @Published var glowEffects = UserDefaults.standard.object(forKey: "glowEffects") as? Bool ?? true {
        didSet { UserDefaults.standard.set(glowEffects, forKey: "glowEffects"); render(); refreshPlants() }
    }
    @Published var plantsOverDock = UserDefaults.standard.object(forKey: "plantsOverDock") as? Bool ?? true {
        didSet { UserDefaults.standard.set(plantsOverDock, forKey: "plantsOverDock"); refreshPlants() }
    }
    @Published var plantSpread = UserDefaults.standard.object(forKey: "plantSpread") as? Bool ?? true {
        didSet { UserDefaults.standard.set(plantSpread, forKey: "plantSpread") }
    }
    private let plantLimit = 16
    @Published var projectorDisplay: String = UserDefaults.standard.string(forKey: "projectorDisplay") ?? "" {
        didSet { UserDefaults.standard.set(projectorDisplay, forKey: "projectorDisplay") }
    }
    @Published private(set) var displayChoices: [String] = []
    @Published private(set) var plantCount = 0
    private var displayIDs: [String] = []
    private var displayNames: [String: String] = [:]
    private var windows: [UUID: NSWindow] = [:]
    private var frames: [CGRect] = []
    private var lightScreens: [Bool] = []
    private var wallpaperPaths: [String] = []
    private var lastWallpaperCheck = -100.0
    private var timer: Timer?
    private var time = 0.0
    private var last = ProcessInfo.processInfo.systemUptime
    private var nextRare = 90.0
    private var food: (position: CGPoint, expires: Double, servings: Int)?
    private var foodWindow: NSWindow?
    private let limit = 16
    private let ciContext = CIContext(options: [.useSoftwareRenderer: true])

    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
        refreshScreens()
        if !restoreAquarium() { reset() }
        if naturalPopulation { ensureJellyfish() }
        for i in plants.indices where plants[i].growthUpdated == nil { plants[i].setRate(plantGrowthRate) }
        refreshPlants()
        saveAquarium()
        NotificationCenter.default.addObserver(self, selector: #selector(willQuit(_:)), name: NSApplication.willTerminateNotification, object: nil)
        let keys = FeedingHotKeys { [weak self] action in
            guard let self = self else { return }
            if action == 1 { self.toggleFeedingMode() }
            else if action == 2 { self.stopFeedingMode() }
            else if action == 3 { self.startPlanting(self.selectedPlantStyle) }
            else if (10...15).contains(action) { self.selectInteraction(Int(action - 10)) }
        }
        hotKeys = keys
        feedingShortcutAvailable = keys.registerToggle()
        keys.registerPlant()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged(_:)), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let tick = Timer(timeInterval: 1.0 / 24, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.update() }
        }
        tick.tolerance = 0.005
        RunLoop.main.add(tick, forMode: .common)
        timer = tick
    }

    @objc private func screensChanged(_ note: Notification) {
        // Release input immediately when the display layout changes.
        stopFeedingMode()
        clearAtmosphere()
        clearHabitat()
        refreshScreens()
    }

    private func refreshScreens() {
        let screens = NSScreen.screens
        frames = screens.map(\.frame)
        displayIDs = screens.map { String(($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0) }
        displayNames = Dictionary(zip(displayIDs, screens.map(\.localizedName)), uniquingKeysWith: { first, _ in first })
        displayChoices = displayIDs
        for i in fish.indices where !contains(fish[i].position) {
            if let f = frames.first { fish[i].position = CGPoint(x: f.midX, y: f.midY) }
        }
        wallpaperPaths = []
        refreshWallpaper()
        refreshPlants()
        render()
    }

    func displayName(_ id: String) -> String { displayNames[id] ?? id }

    @objc private func willQuit(_ note: Notification) { saveAquarium() }

    func saveAquarium() {
        let state = AquariumSave(fish: fish, plants: plants, clock: time, nextRare: nextRare, events: events)
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: "aquariumStateV3")
        }
    }

    private func restoreAquarium() -> Bool {
        guard let data = UserDefaults.standard.data(forKey: "aquariumStateV3"),
              let state = try? JSONDecoder().decode(AquariumSave.self, from: data) else { return false }
        fish = Array(state.fish.prefix(limit + 1))
        plants = Array(state.plants.prefix(plantLimit))
        time = max(0, state.clock)
        nextRare = max(time + 5, state.nextRare)
        events = Array(state.events.prefix(20))
        for i in fish.indices {
            fish[i].panicUntil = 0
            if !contains(fish[i].position), let frame = frames.first {
                fish[i].position = CGPoint(x: frame.midX, y: frame.midY)
            }
            if fish[i].eggUntil == nil { discover(fish[i].species) }
        }
        population = fish.count
        plantCount = plants.count
        render()
        return true
    }

    func showEncyclopedia() {
        stopFeedingMode()
        let view = EncyclopediaView(discovered: discovered, creatures: fish, events: events)
        let controller = NSHostingController(rootView: view)
        if let w = encyclopediaWindow {
            w.contentViewController = controller
            w.makeKeyAndOrderFront(nil)
        } else {
            let w = NSWindow(contentViewController: controller)
            w.title = "Aquarium encyclopedia"
            w.styleMask = [.titled, .closable, .resizable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.setContentSize(CGSize(width: 620, height: 680))
            w.center()
            encyclopediaWindow = w
            w.makeKeyAndOrderFront(nil)
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    private func record(_ message: String) {
        events.insert(message, at: 0)
        if events.count > 20 { events.removeLast() }
    }

    func ensureJellyfish() {
        guard !fish.contains(where: { $0.species == .jellyfish && $0.eggUntil == nil }),
              fish.count <= limit, let frame = frames.first else { return }
        fish.append(PixelFish(position: CGPoint(x: frame.midX, y: frame.midY), species: .jellyfish, now: time))
        discover(.jellyfish)
        population = fish.count
        render()
        saveAquarium()
    }

    func arrangePlants() {
        for display in displayIDs {
            let indices = plants.indices.filter { plants[$0].display == display }
            for (rank, index) in indices.enumerated() {
                plants[index].fraction = (CGFloat(rank) + 0.5) / CGFloat(indices.count)
                plants[index].vertical = 0
                plants[index].style = rank % 4
            }
        }
        refreshPlants()
        saveAquarium()
    }

    func addPlant() {
        guard plants.count < plantLimit, !frames.isEmpty else { return }
        // Choose the least populated display, then the widest available gap.
        let i = frames.indices.min { left, right in
            plants.filter { $0.display == displayIDs[left] }.count < plants.filter { $0.display == displayIDs[right] }.count
        } ?? 0
        let existing = plants.filter { $0.display == displayIDs[i] }
        let candidates: [CGFloat] = [0.08, 0.23, 0.40, 0.56, 0.72, 0.91]
        let fraction = candidates.max { left, right in
            let l = existing.map { abs($0.fraction - left) }.min() ?? 1
            let r = existing.map { abs($0.fraction - right) }.min() ?? 1
            return l < r
        } ?? 0.5
        var plant = AquaticPlant(display: displayIDs[i], fraction: fraction)
        plant.style = Int.random(in: 0...3)
        plant.vertical = 0
        plant.setRate(plantGrowthRate)
        plants.append(plant)
        plantCount = plants.count
        refreshPlants()
        saveAquarium()
    }

    func spreadPlants() {
        for _ in 0..<min(4, plantLimit - plants.count) { addPlant() }
    }

    func removePlant() {
        guard !plants.isEmpty else { return }
        plants.removeLast()
        plantCount = plants.count
        refreshPlants()
        saveAquarium()
    }

    private func plantRoot(_ i: Int) -> CGFloat {
        let screen = NSScreen.screens[i]
        return max(screen.visibleFrame.minY, screen.frame.minY + 52) + 3
    }

    func setPlantGrowthRate(_ rate: Double) {
        guard [0.0, 1.0, 12.0, 60.0, 360.0].contains(rate) else { return }
        for i in plants.indices { plants[i].setRate(rate) }
        plantGrowthRate = rate
        UserDefaults.standard.set(rate, forKey: "plantGrowthRate")
        refreshPlants()
        saveAquarium()
    }

    func adjustPlant(_ id: UUID, hours: Double) {
        guard let i = plants.firstIndex(where: { $0.id == id }) else { return }
        plants[i].setGrowth(plants[i].growth + hours)
        refreshPlants()
        saveAquarium()
    }

    func deletePlant(_ id: UUID) {
        plants.removeAll { $0.id == id }
        plantCount = plants.count
        refreshPlants()
        saveAquarium()
    }

    func applyPopulation(_ counts: [Species: Int]) {
        guard counts.values.allSatisfy({ $0 >= 0 && $0 <= limit }),
              counts.values.reduce(0,+) <= limit, !frames.isEmpty else { return }
        naturalPopulation = false
        for species in Species.allCases {
            let desired = counts[species, default: 0]
            let members = fish.filter { $0.species == species }
            let remove = Set(members.suffix(max(0, members.count - desired)).map(\.id))
            fish.removeAll { remove.contains($0.id) }
        }
        for species in Species.allCases {
            let current = fish.filter { $0.species == species }.count
            for _ in 0..<max(0, counts[species, default: 0] - current) { spawn(species: species) }
        }
        let ids = Set(fish.map(\.id))
        for i in fish.indices {
            if let friend = fish[i].friend, !ids.contains(friend) { fish[i].friend = nil }
        }
        population = fish.count
        render()
        saveAquarium()
    }

    func showManagement() {
        stopFeedingMode()
        let controller = NSHostingController(rootView: AquariumManagementView(aquarium: self))
        if let w = managementWindow {
            w.contentViewController = controller
            w.makeKeyAndOrderFront(nil)
        } else {
            let w = NSWindow(contentViewController: controller)
            w.title = "Manage Aquarium"
            w.styleMask = [.titled, .closable, .resizable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.setContentSize(CGSize(width: 610, height: 680))
            w.center()
            managementWindow = w
            w.makeKeyAndOrderFront(nil)
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    private func refreshPlants() {
        plantDetails = plants
        let ids = Set(plants.map(\.id))
        for id in Array(plantWindows.keys) where !ids.contains(id) {
            plantWindows.removeValue(forKey: id)?.orderOut(nil)
        }
        for plant in plants {
            guard let i = displayIDs.firstIndex(of: plant.display), i < frames.count else {
                plantWindows.removeValue(forKey: plant.id)?.orderOut(nil)
                continue
            }
            let frame = frames[i]
            let w: NSWindow
            if let existing = plantWindows[plant.id] { w = existing }
            else {
                w = makeWindow(size: 240)
                w.contentView = PlantView(frame: CGRect(x: 0, y: 0, width: 240, height: 240))
                plantWindows[plant.id] = w
            }
            let view = w.contentView as? PlantView
            view?.stage = plant.stage
            view?.growthStep = Int(plant.growth / 24 * 44)
            view?.style = plant.style ?? Int(plant.id.uuid.0 % 4)
            view?.glow = glowEffects
            view?.variation = Int(plant.id.uuid.2) % 5
            if !habitatEffects { view?.sway = 0 }
            let y = plantRoot(i)
            let layer = depth(plant.id)
            w.level = aquariumLevel(layer == 0 ? 1 : layer == 1 ? 3 : 5)
            w.alphaValue = layer == 0 ? 0.42 : layer == 1 ? 0.77 : 1
            w.setFrameOrigin(CGPoint(x: frame.minX + frame.width * plant.fraction - 120 + cameraOffset(CGFloat(layer) / 2).x, y: y))
            w.orderFrontRegardless()
        }
        refreshHabitat()
        moveGardenForCamera()
    }

    private func rareEvent() {
        switch Int.random(in: 0...3) {
        case 0:
            let species: Species = .random(rare: true)
            if fish.count < limit {
                spawn(species: species)
                record("A rare " + species.rawValue + " arrived!")
            }
        case 1:
            if let i = fish.indices.filter({ fish[$0].eggUntil == nil && fish[$0].gene == .natural }).randomElement() {
                fish[i].gene = [.golden, .pastel, .midnight, .albino].randomElement()!
                record(fish[i].name + " developed a " + fish[i].gene.rawValue + " color!")
            }
        case 2:
            if fish.count < limit, let frame = frames.randomElement() {
                var egg = PixelFish(position: CGPoint(x: frame.midX, y: frame.midY), species: .random(rare: true), now: time, baby: true, eggUntil: time + 45)
                egg.gene = [.natural, .golden, .pastel].randomElement()!
                fish.append(egg)
                population = fish.count
                record("A mysterious egg appeared.")
            }
        default:
            if let f = frames.randomElement() {
                feed(at: CGPoint(x: f.midX, y: f.midY))
                record("A surprise food shower appeared.")
            }
        }
        saveAquarium()
    }

    private func contains(_ point: CGPoint) -> Bool { frames.contains { $0.contains(point) } }

    private func refreshWallpaper() {
        let screens = NSScreen.screens
        let urls = screens.map { NSWorkspace.shared.desktopImageURL(for: $0) }
        let paths = urls.map { $0?.absoluteString ?? "" }
        guard paths != wallpaperPaths || lightScreens.count != screens.count else { return }
        wallpaperPaths = paths
        lightScreens = urls.map { url in
            guard let url = url, let image = CIImage(contentsOf: url), !image.extent.isEmpty,
                  let filter = CIFilter(name: "CIAreaAverage", parameters: [kCIInputImageKey: image, kCIInputExtentKey: CIVector(cgRect: image.extent)]),
                  let result = filter.outputImage else { return true }
            var rgba = [UInt8](repeating: 0, count: 4)
            rgba.withUnsafeMutableBytes { ptr in
                if let base = ptr.baseAddress {
                    ciContext.render(result, toBitmap: base, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
                }
            }
            return 0.2126 * Double(rgba[0]) + 0.7152 * Double(rgba[1]) + 0.0722 * Double(rgba[2]) > 125
        }
    }

    func quickPlant() { startPlanting(selectedPlantStyle) }

    private func selectInteraction(_ choice: Int) {
        guard feedingMode else { return }
        removePlantMode = choice == 5
        plantingMode = choice > 0
        if (1...4).contains(choice) { selectedPlantStyle = choice - 1 }
        for panel in feedingPanels {
            if let view = panel.contentView as? FeedingOverlay {
                view.planting = plantingMode
                view.selection = choice
                view.needsDisplay = true
            }
        }
        updatePlantToolbar()
        restartFeedingTimeout()
    }

    func startPlanting(_ style: Int) {
        stopFeedingMode()
        selectedPlantStyle = style
        plantingMode = true
        startFeedingMode()
        if !feedingMode { plantingMode = false }
    }

    private func updatePlantToolbar() {
        for panel in feedingPanels {
            if let view = panel.contentView as? FeedingOverlay {
                view.plantStatus = "\(plants.count)/\(plantLimit) plants" + (plants.count >= plantLimit ? " — choose Remove to free space" : "")
                view.needsDisplay = true
            }
        }
    }
    private func removePlantAt(_ point: CGPoint) {
        guard let i = frames.firstIndex(where: { $0.contains(point) }) else { return }
        let frame = frames[i]
        let root = plantRoot(i)
        guard point.y >= root - 12 && point.y <= root + 240 else { return }
        let matching = plants.filter { $0.display == displayIDs[i] && abs(frame.minX + frame.width * $0.fraction - point.x) < 90 }
        if let plant = matching.min(by: { abs(frame.minX + frame.width * $0.fraction - point.x) < abs(frame.minX + frame.width * $1.fraction - point.x) }) {
            deletePlant(plant.id)
        }
        updatePlantToolbar()
    }
    private func plantAt(_ point: CGPoint) {
        guard plants.count < plantLimit else { updatePlantToolbar(); return }
        guard let i = frames.firstIndex(where: { $0.contains(point) }) else { return }
        let frame = frames[i]
        let fraction = max(0.04, min(0.96, (point.x - frame.minX) / frame.width))
        var plant = AquaticPlant(display: displayIDs[i], fraction: fraction)
        plant.style = selectedPlantStyle
        plant.vertical = 0
        plant.setRate(plantGrowthRate)
        plants.append(plant)
        plantCount = plants.count
        record("A new plant was planted.")
        refreshPlants()
        saveAquarium()
        updatePlantToolbar()
    }

    private func fertilizeNear(_ point: CGPoint) {
        guard let i = frames.firstIndex(where: { $0.contains(point) }) else { return }
        let frame = frames[i]
        let root = plantRoot(i)
        let candidates = plants.indices.filter { index in
            let plant = plants[index]
            let x = frame.minX + frame.width * plant.fraction
            return plant.display == displayIDs[i] && plant.stage < 5 &&
                abs(point.x - x) <= 90 && point.y >= root && point.y <= root + CGFloat(65 + plant.stage * 35)
        }
        guard let index = candidates.min(by: {
            abs(point.x - frame.minX - frame.width * plants[$0].fraction) <
            abs(point.x - frame.minX - frame.width * plants[$1].fraction)
        }) else { return }
        plants[index].fertilizerHours = (plants[index].fertilizerHours ?? 0) + 2
        refreshPlants()
        saveAquarium()
    }

    func toggleFeedingMode() {
        if feedingMode { stopFeedingMode() } else { startFeedingMode() }
    }

    private func startFeedingMode() {
        guard !feedingMode, !NSScreen.screens.isEmpty else { return }
        escapeShortcutAvailable = hotKeys?.registerEscape() ?? false
        feedingMode = true
        moveGardenForCamera()
        hotKeys?.registerChoices()
        for screen in NSScreen.screens {
            // Exclude the menu bar and Dock so the menu can always exit mode.
            let rect = screen.visibleFrame
            let panel = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.isReleasedWhenClosed = false
            panel.ignoresMouseEvents = false
            panel.hidesOnDeactivate = false
            panel.becomesKeyOnlyIfNeeded = true
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            let view = FeedingOverlay(frame: CGRect(origin: .zero, size: rect.size))
            view.planting = plantingMode
            view.selection = plantingMode ? selectedPlantStyle + 1 : 0
            view.onSelect = { [weak self] choice in self?.selectInteraction(choice) }
            view.onClick = { [weak self] point, count in
                guard let self = self, self.feedingMode else { return }
                if self.removePlantMode {
                    if count == 1 { self.removePlantAt(point) }
                } else if self.plantingMode {
                    if count == 1 { self.plantAt(point) }
                } else if count >= 2 { self.scatter(at: point) }
                else { self.fertilizeNear(point); self.feed(at: point) }
                self.restartFeedingTimeout()
            }
            view.onExit = { [weak self] in self?.stopFeedingMode() }
            panel.contentView = view
            panel.setFrame(rect, display: true)
            panel.orderFrontRegardless()
            feedingPanels.append(panel)
        }
        updatePlantToolbar()
        restartFeedingTimeout()
    }

    private func restartFeedingTimeout() {
        feedingTimeout?.invalidate()
        // Safety fallback if Escape is unavailable or the user forgets the mode.
        let timeout = Timer(timeInterval: 120, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.stopFeedingMode() }
        }
        RunLoop.main.add(timeout, forMode: .common)
        feedingTimeout = timeout
    }

    func stopFeedingMode() {
        feedingTimeout?.invalidate()
        feedingTimeout = nil
        feedingPanels.forEach { $0.orderOut(nil) }
        feedingPanels.removeAll()
        hotKeys?.unregisterEscape()
        hotKeys?.unregisterChoices()
        escapeShortcutAvailable = false
        feedingMode = false
        plantingMode = false
        removePlantMode = false
    }

    func feedAtCursor() { feed(at: NSEvent.mouseLocation) }
    func scatterAtCursor() { scatter(at: NSEvent.mouseLocation) }
    private func feed(at point: CGPoint) {
        guard contains(point) else { return }
        food = (point, time + 12, 8)
        foodWindow?.orderOut(nil)
        let w = makeWindow(size: 18)
        let dot = NSView(frame: CGRect(x: 0, y: 0, width: 18, height: 18))
        dot.wantsLayer = true
        dot.layer?.backgroundColor = NSColor.systemOrange.cgColor
        dot.layer?.cornerRadius = 9
        w.contentView = dot
        w.setFrameOrigin(CGPoint(x: point.x - 9, y: point.y - 9))
        w.orderFrontRegardless()
        foodWindow = w
    }
    private func scatter(at point: CGPoint) {
        for i in fish.indices where distance(fish[i].position, point) < 500 {
            let p = fish[i].position
            let angle = atan2(p.y - point.y, p.x - point.x) + CGFloat.random(in: -0.4...0.4)
            fish[i].velocity = CGPoint(x: cos(angle) * 145, y: sin(angle) * 145)
            fish[i].panicUntil = time + 3
        }
    }
    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
    private func asleep(_ f: PixelFish) -> Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return f.species != .jellyfish && nightSleep && (f.species.nocturnal ? (hour >= 7 && hour < 23) : (hour >= 23 || hour < 7)) && f.panicUntil <= time
    }
    private func steer(_ i: Int, toward target: CGPoint, strength: CGFloat) {
        let p = fish[i].position
        let d = max(1, distance(p, target))
        fish[i].velocity.x += (target.x - p.x) / d * strength
        fish[i].velocity.y += (target.y - p.y) / d * strength
    }
    private func update() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(now - last, 0.1)
        last = now
        if isPaused { return }
        time += dt
        updateAtmosphere()
        updateHabitat()
        renderMouse = NSEvent.mouseLocation
        if let screen = frames.first(where: { $0.contains(renderMouse) }) {
            let targetX = max(-1, min(1, (renderMouse.x - screen.midX) / max(1, screen.width / 2)))
            let targetY = max(-1, min(1, (renderMouse.y - screen.midY) / max(1, screen.height / 2)))
            let easing = CGFloat(1 - exp(-dt * 5))
            parallax.x += (targetX - parallax.x) * easing
            parallax.y += (targetY - parallax.y) * easing
            moveGardenForCamera()
        }
        if time - lastWallpaperCheck > 60 {
            lastWallpaperCheck = time
            if adaptWallpaper { refreshWallpaper() }
        }
        if time >= nextRare {
            nextRare = time + Double.random(in: 300...900)
            if naturalPopulation { rareEvent() }
        }
        if time - lastSave >= 30 { lastSave = time; saveAquarium() }
        if time - lastPlantRefresh >= 5 {
            lastPlantRefresh = time
            if plantSpread && plants.count < plantLimit,
               let newest = plants.map(\.planted).max(),
               Date().timeIntervalSince(newest) >= 21600 { addPlant() }
            refreshPlants()
        }
        let schoolSnapshot = fish
        let mouse = NSEvent.mouseLocation
        let dockFrame = NSScreen.main?.visibleFrame
        let gather = dockGathering && Int(time / 35) % 4 == 3
        var eggs: [PixelFish] = []
        for i in fish.indices {
            if let hatch = fish[i].eggUntil {
                if time >= hatch {
                    fish[i].eggUntil = nil
                    fish[i].bornAt = time
                    discover(fish[i].species)
                    record(fish[i].name + " hatched!")
                    saveAquarium()
                }
                continue
            }
            let sleeping = asleep(fish[i])
            let panic = fish[i].panicUntil > time
            let p = fish[i].position
            if !panic && !sleeping {
                let personality = fish[i].personality
                // Smooth, individual heading changes instead of frame-by-frame jitter.
                let heading = atan2(fish[i].velocity.y, fish[i].velocity.x)
                let turn = CGFloat(sin(time * 0.83 + fish[i].phase) * 0.75 +
                    sin(time * 0.31 + fish[i].phase * 2) * 0.45) * CGFloat(dt)
                let length = max(1, hypot(fish[i].velocity.x, fish[i].velocity.y))
                fish[i].velocity = CGPoint(x: cos(heading + turn) * length,
                                           y: sin(heading + turn) * length)
                if let meal = food {
                    steer(i, toward: meal.position, strength: 4)
                    if distance(p, meal.position) < 28 && meal.servings > 0 {
                        fish[i].meals += 1
                        fish[i].size = min(7, fish[i].size + 0.35)
                        food?.servings -= 1
                        // One serving per visit: move the remaining food slightly.
                        food?.position.x += 45
                    }
                } else if followCursor && personality != .shy && distance(p, mouse) < 420 && distance(p, mouse) > 75 {
                    steer(i, toward: mouse, strength: personality == .curious ? 2.2 : 0.7)
                } else if followCursor && personality == .shy && distance(p, mouse) < 130 {
                    steer(i, toward: mouse, strength: -2)
                } else if gather, let d = dockFrame {
                    steer(i, toward: CGPoint(x: d.midX, y: d.minY + 65), strength: 1.3)
                } else if let friend = fish[i].friend, let other = fish.first(where: { $0.id == friend }), distance(p, other.position) > 95 {
                    steer(i, toward: other.position, strength: 1.0)
                }
                if habitatEffects && food == nil && personality == .shy &&
                    Int(time / 12 + fish[i].phase) % 4 == 0,
                    let screenIndex = frames.firstIndex(where: { $0.contains(p) }) {
                    let frame = frames[screenIndex]
                    let nearby = plants.filter { $0.display == displayIDs[screenIndex] && $0.growth > 8 }
                    if let plant = nearby.min(by: { abs(frame.minX + frame.width * $0.fraction - p.x) < abs(frame.minX + frame.width * $1.fraction - p.x) }) {
                        steer(i, toward: CGPoint(x: frame.minX + frame.width * plant.fraction, y: plantRoot(screenIndex) + 65), strength: 2.0)
                    }
                }
                if schooling && fish[i].species.schools {
                    let species = fish[i].species
                    let id = fish[i].id
                    let neighbors = schoolSnapshot.filter { $0.id != id && $0.species == species && $0.eggUntil == nil && distance($0.position, p) < 220 }
                    for other in neighbors {
                        let d = distance(p, other.position)
                        if d < 48 { steer(i, toward: other.position, strength: -1.4) }
                        else {
                            steer(i, toward: other.position, strength: 0.35)
                            fish[i].velocity.x += (other.velocity.x - fish[i].velocity.x) * 0.012
                            fish[i].velocity.y += (other.velocity.y - fish[i].velocity.y) * 0.012
                        }
                    }
                }
                if !projectorDisplay.isEmpty, personality == .explorer, food == nil,
                   let j = displayIDs.firstIndex(of: projectorDisplay), j < frames.count,
                   Int(time / 60) % 3 == 2 {
                    let target = frames[j]
                    steer(i, toward: CGPoint(x: target.midX, y: target.midY), strength: 1.2)
                }
                if fish[i].friend == nil && personality == .social {
                    if let other = fish.first(where: { $0.id != fish[i].id && $0.eggUntil == nil && $0.friend == nil && distance($0.position, p) < 180 }),
                       let j = fish.firstIndex(where: { $0.id == other.id }) {
                        let ownID = fish[i].id
                        fish[i].friend = other.id
                        fish[j].friend = ownID
                    }
                }
                if naturalPopulation && fish[i].meals >= 3 && time - fish[i].lastEgg > 90 && fish[i].friend != nil && fish.count + eggs.count < limit {
                    fish[i].lastEgg = time
                    fish[i].meals -= 3
                    var egg = PixelFish(position: p, species: fish[i].species, now: time, baby: true, eggUntil: time + 45)
                    let partner = schoolSnapshot.first { $0.id == fish[i].friend && $0.species == fish[i].species }
                    egg.gene = .inherited(fish[i].gene, partner?.gene ?? fish[i].gene)
                    egg.personality = Bool.random() ? fish[i].personality : (partner?.personality ?? egg.personality)
                    egg.parents = [fish[i].id] + (partner.map { [$0.id] } ?? [])
                    eggs.append(egg)
                }
            }
            // Velocity is stored at 1x; scale travel only, leaving timers unchanged.
            let cruise: CGFloat = fish[i].species.crawler ? (fish[i].species == .snail ? 13 : 27) : fish[i].personality == .explorer ? 85 :
                fish[i].personality == .sleepy ? 35 : 55
            let target: CGFloat = panic ? 145 : sleeping ? 6 :
                cruise * (0.9 + 0.1 * CGFloat(sin(time * 0.9 + fish[i].phase)))
            let v = fish[i].velocity
            let speed = hypot(v.x, v.y)
            let heading = speed > 0.01 ? atan2(v.y, v.x) : CGFloat(fish[i].phase)
            let blend = 1 - CGFloat(exp(-3 * dt))
            let eased = speed + (target - speed) * blend
            let minimum: CGFloat = panic ? 100 : sleeping ? 3 : cruise * 0.65
            let cap: CGFloat = panic ? 145 : sleeping ? 6 : cruise * 1.15
            let length = max(minimum, min(cap, eased))
            fish[i].velocity = CGPoint(x: cos(heading) * length, y: sin(heading) * length)
            let z = swimmingDepth(fish[i])
            let step = CGFloat(dt * swimSpeed) * (depthEnabled ? 0.65 + 0.52 * z : 1)
            let current = depthEnabled ? CGFloat(sin(time * 0.12 + Double(z) * 3)) * (2 + z * 5) : 0
            var next = CGPoint(x: p.x + (fish[i].velocity.x + current) * step, y: p.y + fish[i].velocity.y * step)
            if fish[i].species == .jellyfish && !panic && food == nil {
                let pulse = CGFloat(sin(time * 1.7 + fish[i].phase))
                let drift = CGFloat(sin(time * 0.18 + fish[i].phase))
                next = CGPoint(x: p.x + (drift * 8 + current) * step,
                               y: p.y + (pulse * 15 + 5 * drift) * step)
                if let screen = NSScreen.screens.first(where: { $0.frame.contains(p) }) {
                    next.y = max(screen.visibleFrame.minY + 45, min(screen.visibleFrame.maxY - 45, next.y))
                }
            }
            if fish[i].species.crawler, let frame = frames.first(where: { $0.contains(p) }) {
                let floor = frame.minY + 65
                let direction: CGFloat = fish[i].velocity.x >= 0 ? 1 : -1
                let descent = max(-length * step, min(length * step, floor - p.y))
                next = CGPoint(x: p.x + direction * length * step, y: p.y + descent)
            }
            if contains(next) {
                fish[i].position = next
            } else {
                // Reflect only blocked axes, allowing travel through shared display edges.
                let horizontal = CGPoint(x: next.x, y: p.y)
                let vertical = CGPoint(x: p.x, y: next.y)
                let canX = contains(horizontal)
                let canY = contains(vertical)
                if !canX { fish[i].velocity.x *= -1 }
                if !canY { fish[i].velocity.y *= -1 }
                if canX && canY {
                    // Diagonal step into a gap between screens.
                    fish[i].velocity.x *= -1
                    fish[i].velocity.y *= -1
                } else if canX {
                    fish[i].position = horizontal
                } else if canY {
                    fish[i].position = vertical
                }
            }
            if abs(fish[i].velocity.x) > 2 { fish[i].facingRight = fish[i].velocity.x > 0 }
            if !sleeping && fish[i].size < 4.8 { fish[i].size = min(4.8, fish[i].size + CGFloat(dt) * 0.006) }
        }
        if !eggs.isEmpty {
            fish.append(contentsOf: eggs)
            population = fish.count
            saveAquarium()
        }
        if let meal = food {
            if meal.expires < time || meal.servings <= 0 {
                food = nil
                foodWindow?.orderOut(nil)
                foodWindow = nil
            } else {
                foodWindow?.setFrameOrigin(CGPoint(x: meal.position.x - 9, y: meal.position.y - 9))
            }
        }
        render()
    }

    private func discover(_ species: Species) {
        if discovered.insert(species.rawValue).inserted {
            UserDefaults.standard.set(Array(discovered).sorted(), forKey: "species")
        }
    }
    private func makeWindow(size: CGFloat) -> NSWindow {
        let w = NSWindow(contentRect: CGRect(x: 0, y: 0, width: size, height: size), styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true
        w.hidesOnDeactivate = false
        w.isReleasedWhenClosed = false
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        return w
    }
    private func render() {
        let counts = Dictionary(grouping: fish, by: \.species).mapValues { $0.count }
        if counts != speciesCounts { speciesCounts = counts }
        let ids = Set(fish.map(\.id))
        for id in Array(windows.keys) where !ids.contains(id) {
            windows.removeValue(forKey: id)?.orderOut(nil)
        }
        for f in fish {
            let w: NSWindow
            if let existing = windows[f.id] { w = existing }
            else {
                w = makeWindow(size: 140)
                w.contentView = FishView(frame: CGRect(x: 0, y: 0, width: 140, height: 140))
                windows[f.id] = w
                w.setFrameOrigin(CGPoint(x: f.position.x - 70, y: f.position.y - 70))
                w.orderFrontRegardless()
            }
            let index = frames.firstIndex(where: { $0.contains(f.position) }) ?? 0
            let light = adaptWallpaper && index < lightScreens.count ? lightScreens[index] : true
            let z = swimmingDepth(f)
            let layer = z < 0.33 ? 0 : z < 0.72 ? 1 : 2
            var offset = layer == 0 ? 0 : layer == 1 ? 2 : 6
            if habitatEffects && f.personality == .shy && Int(time / 12 + f.phase) % 4 == 0 { offset = 0 }
            let level = aquariumLevel(offset)
            if w.level != level { w.level = level }
            w.alphaValue = depthEnabled ? 0.32 + 0.68 * pow(z, 0.85) : 1
            // Scale the already rendered sprite slightly, not its underlying pixel grid.
            let factor: CGFloat = depthEnabled ? 0.52 + 0.53 * z : 1
            if let view = w.contentView as? FishView {
                view.configure(f, time: time, asleep: asleep(f), light: light, scale: CGFloat(creatureScale), glow: glowEffects)
                view.wantsLayer = true
                if let backing = view.layer {
                    backing.magnificationFilter = .nearest
                    backing.minificationFilter = .nearest
                    backing.setAffineTransform(CGAffineTransform(scaleX: factor, y: factor))
                }
            }
            var center = f.position
            if depthEnabled {
                let shift = cameraOffset(z)
                center.x += shift.x
                center.y += shift.y
            }
            if NSScreen.screens.indices.contains(index) {
                let safe = NSScreen.screens[index].visibleFrame
                center.y = min(max(center.y, safe.minY + 22), safe.maxY - 25)
                center.x = min(max(center.x, safe.minX + 22), safe.maxX - 22)
            }
            w.setFrameOrigin(CGPoint(x: center.x - 70, y: center.y - 70))
        }
    }
    private func spawn(species: Species) {
        guard fish.count < limit, let frame = frames.randomElement() else { return }
        let p = CGPoint(x: CGFloat.random(in: frame.minX..<frame.maxX), y: CGFloat.random(in: frame.minY..<frame.maxY))
        fish.append(PixelFish(position: p, species: species, now: time))
        discover(species)
        population = fish.count
        render()
    }
    func addFish() { spawn(species: .random()); saveAquarium() }
    func addSpecies(_ species: Species) { spawn(species: species); saveAquarium() }
    func addCrab() { spawn(species: .crab); saveAquarium() }
    func addSnail() { spawn(species: .snail); saveAquarium() }
    func sendToProjector() {
        guard let i = displayIDs.firstIndex(of: projectorDisplay), i < frames.count else { return }
        let f = frames[i]
        for j in fish.indices where fish[j].eggUntil == nil && !fish[j].species.crawler {
            fish[j].position = CGPoint(x: CGFloat.random(in: (f.minX + 1)..<f.maxX), y: CGFloat.random(in: (f.minY + 1)..<f.maxY))
        }
        render()
        saveAquarium()
    }
    func removeFish() {
        guard let removed = fish.popLast() else { return }
        for i in fish.indices where fish[i].friend == removed.id { fish[i].friend = nil }
        population = fish.count
        render()
        saveAquarium()
    }
    func togglePause() { isPaused.toggle() }
    func reset() {
        fish.removeAll()
        food = nil
        foodWindow?.orderOut(nil)
        foodWindow = nil
        population = 0
        for species in Species.allCases where !species.rare && !species.crawler { spawn(species: species) }
        addFish()
        if naturalPopulation { ensureJellyfish() }
        render()
        saveAquarium()
    }
}
