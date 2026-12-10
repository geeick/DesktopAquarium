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
    private var glow = true
    private var scale: CGFloat = 1
    private var cachedImage: CGImage?
    private struct SpriteKey: Hashable {
        let species: Species
        let gene: FishGene
        let right: Bool
        let frame: Int
        let pixel: Int
        let asleep: Bool
        let egg: Bool
        let light: Bool
        let glow: Bool
    }
    private static var sprites: [SpriteKey: CGImage] = [:]

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    func configure(_ fish: PixelFish, time: Double, asleep: Bool, light: Bool, scale: CGFloat = 1, glow: Bool = true) {
        let frame = asleep ? 0 : Int(time * fish.species.animationRate + fish.phase) % 2
        let puff = fish.species == .puffer && fish.panicUntil > time
        let size = max(1, min(3, ((fish.size + (puff ? 1 : 0)) * 0.50 * scale).rounded()))
        let activeGlow = glow && (fish.species.nocturnal || fish.gene == .midnight) && !asleep && fish.eggUntil == nil
        if species != fish.species || right != fish.facingRight || frameIndex != frame ||
            pixel != size || self.asleep != asleep || egg != (fish.eggUntil != nil) || lightBackground != light || gene != fish.gene || inflated != puff || self.glow != activeGlow || self.scale != scale {
            self.glow = activeGlow
            self.scale = scale
            gene = fish.gene
            inflated = puff
            species = fish.species
            right = fish.facingRight
            frameIndex = frame
            pixel = size
            self.asleep = asleep
            egg = fish.eggUntil != nil
            lightBackground = light
            cachedImage = nil
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let key = SpriteKey(species: species, gene: gene, right: right, frame: frameIndex, pixel: Int(pixel), asleep: asleep, egg: egg, light: lightBackground, glow: glow)
        if let image = cachedImage ?? (bounds.width == 140 && bounds.height == 140 ? Self.sprites[key] : nil) {
            cachedImage = image
            ctx.saveGState()
            ctx.translateBy(x: 0, y: bounds.height)
            ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .none
            ctx.draw(image, in: bounds)
            ctx.restoreGState()
            return
        }
        // Draw the small sprite into a fixed-size image, cached across individuals.
        guard let bitmap = CGContext(data: nil, width: Int(bounds.width), height: Int(bounds.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        bitmap.translateBy(x: 0, y: bounds.height)
        bitmap.scaleBy(x: 1, y: -1)
        bitmap.setShouldAntialias(false)
        let rows = egg ? ["..OO..",".OWWO.","OWWWWO","OWWHWO",".OWWO.","..OO.."] : species.art
        let width = rows.map { $0.count }.max() ?? 17
        let originX = (((bounds.width - CGFloat(width) * pixel) / 2) / pixel).rounded() * pixel
        let originY = (((bounds.height - CGFloat(rows.count) * pixel) / 2) / pixel).rounded() * pixel
        let base = gene.tint(species.color)
        let outline: NSColor = lightBackground ? NSColor(calibratedWhite: 0.13, alpha: 1) : NSColor(calibratedWhite: 0.31, alpha: 1)
        if glow {
            let color = species == .lanternfish ? NSColor.systemYellow : NSColor.systemCyan
            let center = CGPoint(x: bounds.midX, y: bounds.midY)
            let radius = max(CGFloat(width), CGFloat(rows.count)) * pixel * 0.52
            let colors = [color.withAlphaComponent(0.24).cgColor, color.withAlphaComponent(0).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                bitmap.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
            }
        }
        for (y, row) in rows.enumerated() {
            for (x, ch) in row.enumerated() where ch != "." {
                var c: NSColor
                switch ch {
                case "O": c = outline
                case "W": c = .white
                case "G": c = .systemYellow
                case "K": c = asleep ? outline : gene == .albino ? .systemPink : .black
                case "H": c = base.blended(withFraction: species == .jellyfish ? 0.78 : 0.45, of: .white) ?? base
                case "S": c = species == .tetra ? .systemRed : (base.blended(withFraction: 0.35, of: .black) ?? base)
                case "T": c = (base.blended(withFraction: 0.55, of: .white) ?? base).withAlphaComponent(species == .jellyfish ? 0.85 : 1)
                default: c = species == .jellyfish ? base.withAlphaComponent(0.72) : base
                }
                var yy = y
                if !egg && frameIndex == 1 {
                    if species == .jellyfish && y > 7 { yy += x % 2 }
                    else if species == .crab && y > 6 { yy -= x % 2 }
                    else if species == .snail && x > 12 && y < 6 { yy += 1 }
                    else if species == .axolotl && ch == "T" { yy += 1 }
                    else if !species.crawler && species != .seahorse && x < 3 { yy += y < 4 ? 1 : -1 }
                }
                let xx = right ? x : width - 1 - x
                bitmap.setFillColor(c.cgColor)
                bitmap.fill(CGRect(x: originX + CGFloat(xx) * pixel, y: originY + CGFloat(yy) * pixel, width: pixel, height: pixel))
            }
        }
        if let image = bitmap.makeImage() {
            // Limit shared cache memory; each view retains only its current sprite.
            if Self.sprites.count >= 96 { Self.sprites.removeAll(keepingCapacity: true) }
            // Encyclopedia views use a different canvas size, so don't mix their cache entries.
            if bounds.width == 140 && bounds.height == 140 { Self.sprites[key] = image }
            cachedImage = image
            ctx.saveGState()
            ctx.translateBy(x: 0, y: bounds.height)
            ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .none
            ctx.draw(image, in: bounds)
            ctx.restoreGState()
        }
    }
}
