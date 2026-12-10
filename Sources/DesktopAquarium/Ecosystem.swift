import AppKit
import SwiftUI

struct AquaticPlant: Codable, Identifiable {
    var id = UUID()
    var display: String
    var fraction: CGFloat
    var planted = Date()
    var vertical: CGFloat? = nil
    var style: Int? = nil
    var fertilizerHours: Double? = nil
    var accumulatedHours: Double? = nil
    var growthUpdated: Date? = nil
    var growthRate: Double? = nil
    var growth: Double {
        let age = accumulatedHours ?? max(0, Date().timeIntervalSince(planted)) / 3600
        let extra = growthUpdated.map { max(0, Date().timeIntervalSince($0)) / 3600 * (growthRate ?? 1) } ?? 0
        return max(0, min(24, age + extra + (fertilizerHours ?? 0)))
    }
    var stage: Int { max(1, min(5, 1 + Int(growth / 6))) }
    mutating func setRate(_ rate: Double) {
        accumulatedHours = growth
        fertilizerHours = 0
        growthUpdated = Date()
        growthRate = rate
    }
    mutating func setGrowth(_ hours: Double) {
        accumulatedHours = max(0, min(24, hours))
        fertilizerHours = 0
        growthUpdated = Date()
    }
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
    var growthStep = 0 { didSet { if oldValue != growthStep { needsDisplay = true } } }
    var sway = 0 { didSet { if oldValue != sway { needsDisplay = true } } }
    var variation = 2 { didSet { if oldValue != variation { needsDisplay = true } } }
    var style = 0 { didSet { if oldValue != style { needsDisplay = true } } }
    var glow = true { didSet { if oldValue != glow { needsDisplay = true } } }
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let palette: [NSColor] = [
            NSColor(calibratedRed: 0.25, green: 0.48, blue: 0.20, alpha: 1),
            NSColor(calibratedRed: 0.15, green: 0.53, blue: 0.42, alpha: 1),
            NSColor(calibratedRed: 0.48, green: 0.34, blue: 0.68, alpha: 1),
            NSColor(calibratedRed: 0.75, green: 0.38, blue: 0.45, alpha: 1)]
        let base = palette[style % 4]
        let light = base.blended(withFraction: 0.38, of: .white) ?? base
        let dark = base.blended(withFraction: 0.40, of: .black) ?? base
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor) {
            ctx.setFillColor(color.cgColor)
            // Match the default adult fish's two-point pixel grid.
            let unit: CGFloat = 2
            ctx.fill(CGRect(x: ((x + CGFloat(sway) * y / 40) / unit).rounded() * unit,
                            y: (y / unit).rounded() * unit,
                            width: max(unit, (w / unit).rounded() * unit),
                            height: max(unit, (h / unit).rounded() * unit)))
        }
        func tip(_ x: CGFloat, _ y: CGFloat) {
            guard glow && (style == 1 || style == 2) else { return }
            let c = CGPoint(x: x, y: y)
            let colors = [light.withAlphaComponent(0.65).cgColor, light.withAlphaComponent(0).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: 14, options: [])
            }
            rect(x - 2, y - 2, 4, 4, .white)
        }
        if style < 2 {
            for stem in -1...1 {
                let count = max(4, 5 + Int(Double(growthStep) * (0.68 + Double(variation) * 0.08)) - abs(stem) * (3 + variation))
                for row in 0..<count {
                    let t = Double(row) / Double(count)
                    let bend = CGFloat(sin(t * 5.5 + Double(stem)) * 13)
                    let x = bounds.midX + CGFloat(stem * 24) + bend + CGFloat(stem * row) * 0.5
                    let y = CGFloat(row * 4)
                    let width = CGFloat(max(3, Int(12 * sin(.pi * (0.12 + 0.85 * t)))))
                    rect(x-width/2, y, width, 5, dark)
                    rect(x-width/2+2, y, max(1,width-3), 5, base)
                    rect(x+width/4, y, 2, 4, light)
                    if style == 1 && row % 6 == 3 {
                        let side: CGFloat = row % 12 == 3 ? -1 : 1
                        for j in 0..<8 {
                            let w = CGFloat(max(2, 9-abs(j-3)*2))
                            rect(x+side*CGFloat(j*3),y+CGFloat(j*2),w,4,base)
                            rect(x+side*CGFloat(j*3),y+CGFloat(j*2)+3,w,1,light)
                        }
                    }
                    if row == count-1 { tip(x,y) }
                }
            }
        } else {
            func branch(_ x: CGFloat, _ y: CGFloat, _ angle: Double, _ length: Int, _ depth: Int) {
                var px = x, py = y
                for i in 0..<length {
                    let width: CGFloat = depth == 0 ? 8 : depth == 1 ? 5 : 3
                    rect(px-width/2,py,width,5,dark)
                    rect(px-width/2+1,py,max(1,width-2),4,base)
                    rect(px,py+3,2,2,light)
                    px += CGFloat(cos(angle)*3)
                    py += CGFloat(sin(angle)*3)
                    if depth < 2 && i == length/2 {
                        branch(px,py,angle+0.65,max(3,length/2),depth+1)
                        branch(px,py,angle-0.75,max(3,length/2),depth+1)
                    }
                }
                tip(px,py)
            }
            for stem in -1...1 {
                branch(bounds.midX+CGFloat(stem*14),0,.pi/2+Double(stem)*0.38,max(5, 5 + growthStep * (5 + variation) / 12),0)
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
