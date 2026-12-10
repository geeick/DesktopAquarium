import AppKit
import QuartzCore

struct AquariumParticle {
    let id = UUID()
    var position: CGPoint
    let bubble: Bool
    let born: Double
    let phase = Double.random(in: 0...6.28)
}

final class AquariumParticleView: NSView {
    let bubble: Bool
    init(bubble: Bool) {
        self.bubble = bubble
        super.init(frame: CGRect(x: 0, y: 0, width: 12, height: 12))
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        ctx.setFillColor(NSColor(calibratedRed: 0.76, green: 0.94, blue: 1, alpha: 0.9).cgColor)
        let pixels = bubble ? [(4,2),(6,2),(2,4),(8,4),(2,6),(8,6),(4,8),(6,8),(4,6)] : [(6,6)]
        for (x,y) in pixels { ctx.fill(CGRect(x: x, y: y, width: 2, height: 2)) }
    }
}
