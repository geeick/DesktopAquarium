import AppKit
import SwiftUI

struct AquaticPlant: Codable, Identifiable {
    var id = UUID()
    var display: String
    var fraction: CGFloat
    var planted = Date()
    var stage: Int { max(1, min(5, 1 + Int(max(0, Date().timeIntervalSince(planted)) / 21600))) }
}

struct AquariumSave: Codable {
    var fish: [PixelFish]
    var plants: [AquaticPlant]
    var clock: Double
    var nextRare: Double
    var events: [String]
}

final class PlantView: NSView {
    var stage = 1 { didSet { if oldValue != stage { needsDisplay = true } } }
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let center = bounds.midX
        for stem in -1...1 {
            let height = stage * 3 + (stem == 0 ? 2 : 0)
            for row in 0..<height {
                let x = center + CGFloat(stem * 10 + (row % 3 - 1) * stem * 3)
                let y = CGFloat(5 + row * 5)
                NSColor.systemGreen.setFill()
                NSBezierPath(rect: CGRect(x: x, y: y, width: 5, height: 5)).fill()
                if row % 3 == 1 {
                    NSColor.systemMint.setFill()
                    NSBezierPath(rect: CGRect(x: x + CGFloat(row % 2 == 0 ? -9 : 5), y: y, width: 9, height: 5)).fill()
                }
            }
        }
        NSColor.systemBrown.setFill()
        NSBezierPath(rect: CGRect(x: center - 18, y: 0, width: 36, height: 7)).fill()
    }
}

struct SpeciesSprite: NSViewRepresentable {
    let species: Species
    func makeNSView(context: Context) -> FishView {
        let view = FishView(frame: CGRect(x: 0, y: 0, width: 100, height: 72))
        updateNSView(view, context: context)
        return view
    }
    func updateNSView(_ view: FishView, context: Context) {
        var fish = PixelFish(position: .zero, species: species, now: 0)
        fish.size = 4
        fish.phase = 0
        view.configure(fish, time: 0, asleep: false, light: true)
    }
}

struct EncyclopediaView: View {
    let discovered: Set<String>
    let creatures: [PixelFish]
    let events: [String]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Aquarium encyclopedia").font(.largeTitle.bold())
                Text("\(discovered.count) of \(Species.allCases.count) species discovered").foregroundStyle(.secondary)
                ProgressView(value: Double(discovered.count), total: Double(Species.allCases.count))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))], spacing: 12) {
                    ForEach(Species.allCases, id: \.self) { species in
                        VStack(spacing: 4) {
                            if discovered.contains(species.rawValue) {
                                SpeciesSprite(species: species).frame(width: 100, height: 72)
                                Text(species.rawValue.capitalized).font(.headline)
                                Text(species.rare ? "Rare" : "Common").font(.caption).foregroundStyle(.secondary)
                            } else {
                                Image(systemName: "questionmark").font(.largeTitle).frame(height: 72)
                                Text("Undiscovered").font(.headline)
                            }
                        }.frame(maxWidth: .infinity).padding(8)
                            .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                Text("Your creatures").font(.title2.bold())
                ForEach(creatures) { fish in
                    HStack {
                        Text(fish.name).bold()
                        Spacer()
                        Text(fish.species.rawValue.capitalized)
                        Text(fish.gene.rawValue.capitalized).foregroundStyle(.secondary)
                        Text(fish.eggUntil == nil ? fish.personality.rawValue.capitalized : "Egg").foregroundStyle(.secondary)
                    }
                }
                Text("Recent events").font(.title2.bold())
                ForEach(Array(events.enumerated()), id: \.offset) { entry in
                    Text(entry.element).font(.callout)
                }
            }.padding(22)
        }.frame(minWidth: 520, minHeight: 460)
    }
}
