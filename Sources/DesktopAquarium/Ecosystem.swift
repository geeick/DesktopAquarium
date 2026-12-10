import AppKit
import SwiftUI

struct AquaticPlant: Codable, Identifiable {
    var id = UUID()
    var display: String
    var fraction: CGFloat
    var planted = Date()
    var vertical: CGFloat? = nil
    var style: Int? = nil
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
    var style = 0 { didSet { if oldValue != style { needsDisplay = true } } }
    var glow = true { didSet { if oldValue != glow { needsDisplay = true } } }
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let center = bounds.midX
        let palette: [NSColor] = [NSColor(calibratedRed: 0.20, green: 0.57, blue: 0.37, alpha: 1), .systemTeal, .systemPurple, .systemPink]
        let color = palette[style % palette.count]
        let highlight = color.blended(withFraction: 0.40, of: .white) ?? color
        let shade = color.blended(withFraction: 0.35, of: .black) ?? color
        func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: NSColor) {
            ctx.setFillColor(c.cgColor)
            ctx.fill(CGRect(x: x.rounded(), y: y.rounded(), width: w, height: h))
        }
        for stem in -2...2 {
            let height = 10 + stage * 7 - abs(stem) * 3
            for row in 0..<height {
                let bend = CGFloat(sin(Double(row) * 0.24 + Double(stem)) * Double(6 + abs(stem) * 2))
                let x = center + CGFloat(stem * 15) + bend + CGFloat(stem * row) * 0.35
                let y = CGFloat(5 + row * 5)
                block(x, y, 4, 6, shade)
                block(x + 2, y, 3, 6, color)
                if row % (style < 2 ? 4 : 3) == 2 {
                    let side: CGFloat = (row / 3 + stem) % 2 == 0 ? -1 : 1
                    for leaf in 1...3 {
                        let offset = CGFloat(leaf * 4) * side
                        block(x + offset, y + CGFloat(leaf * 2), 5, 4, color)
                        block(x + offset, y + CGFloat(leaf * 2) + 2, 3, 2, highlight)
                    }
                }
                if glow && (style == 1 || style == 2) && row == height - 1 {
                    let point = CGPoint(x: x + 2, y: y + 3)
                    let colors = [highlight.withAlphaComponent(0.55).cgColor, highlight.withAlphaComponent(0).cgColor] as CFArray
                    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                        ctx.drawRadialGradient(gradient, startCenter: point, startRadius: 0, endCenter: point, endRadius: 13, options: [])
                    }
                    block(x, y, 4, 4, .white)
                }
            }
        }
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
