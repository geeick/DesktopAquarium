import AppKit

// Each creature owns a tiny transparent window. No full-screen render targets.
final class FishView: NSView {
    private var species: Species = .goldfish
    private var right = true
    private var frameIndex = 0
    private var pixel: CGFloat = 4
    private var asleep = false
    private var egg = false
    private var lightBackground = false
    private var gene: FishGene = .natural
    private var inflated = false

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    func configure(_ fish: PixelFish, time: Double, asleep: Bool, light: Bool) {
        let frame = asleep ? 0 : Int(time * fish.species.animationRate + fish.phase) % 2
        let puff = fish.species == .puffer && fish.panicUntil > time
        let size = (fish.size + (puff ? 1 : 0)).rounded(.down)
        if species != fish.species || right != fish.facingRight || frameIndex != frame ||
            pixel != size || self.asleep != asleep || egg != (fish.eggUntil != nil) || lightBackground != light || gene != fish.gene || inflated != puff {
            gene = fish.gene
            inflated = puff
            species = fish.species
            right = fish.facingRight
            frameIndex = frame
            pixel = size
            self.asleep = asleep
            egg = fish.eggUntil != nil
            lightBackground = light
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let rows = egg ? ["..OO..",".OWWO.","OWWWWO","OWWHWO",".OWWO.","..OO.."] : species.art
        let width = rows.map { $0.count }.max() ?? 17
        let originX = ((bounds.width - CGFloat(width) * pixel) / 2).rounded()
        let originY = ((bounds.height - CGFloat(rows.count) * pixel) / 2).rounded()
        let base = gene.tint(species.color)
        let outline: NSColor = lightBackground ? NSColor(calibratedWhite: 0.13, alpha: 1) : NSColor(calibratedWhite: 0.31, alpha: 1)
        for (y, row) in rows.enumerated() {
            for (x, ch) in row.enumerated() where ch != "." {
                var c: NSColor
                switch ch {
                case "O": c = outline
                case "W": c = .white
                case "K": c = asleep ? outline : gene == .albino ? .systemPink : .black
                case "H": c = base.blended(withFraction: 0.45, of: .white) ?? base
                case "S": c = species == .tetra ? .systemRed : (base.blended(withFraction: 0.35, of: .black) ?? base)
                case "T": c = base.blended(withFraction: 0.3, of: .white) ?? base
                default: c = base
                }
                var yy = y
                if !egg && frameIndex == 1 {
                    if species == .jellyfish && y > 5 { yy += x % 2 }
                    else if species == .crab && y > 6 { yy -= x % 2 }
                    else if species == .snail && x > 12 && y < 6 { yy += 1 }
                    else if species == .axolotl && ch == "T" { yy += 1 }
                    else if !species.crawler && x < 3 { yy += y < 4 ? 1 : -1 }
                }
                let xx = right ? x : width - 1 - x
                c.setFill()
                NSBezierPath(rect: CGRect(x: originX + CGFloat(xx) * pixel, y: originY + CGFloat(yy) * pixel, width: pixel, height: pixel)).fill()
            }
        }
    }
}
