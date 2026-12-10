import AppKit

final class SeabedView: NSView {
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let rows = ["............................",".......HH...................",".....HHBBHH.................","....HBBBBBBH......SS........","...HBBBBBBBBH....SWWSS......","..HBBBBBBDDDDH..SWWWWSS.....",".DBBBBBBDDDDDDD.SWWWWSS.....","DDDDDDDDDDDDDDDDSSSSSSSS...."]
        let colors: [Character: NSColor] = ["H": NSColor(calibratedRed: 0.48,green: 0.58,blue: 0.58,alpha: 1),"B": NSColor(calibratedRed: 0.31,green: 0.43,blue: 0.47,alpha: 1),"D": NSColor(calibratedRed: 0.19,green: 0.30,blue: 0.35,alpha: 1),"S": NSColor(calibratedRed: 0.65,green: 0.52,blue: 0.45,alpha: 1),"W": NSColor(calibratedRed: 0.85,green: 0.75,blue: 0.62,alpha: 1)]
        for (y,row) in rows.enumerated() {
            for (x,ch) in row.enumerated() {
                if let color = colors[ch] {
                    ctx.setFillColor(color.cgColor)
                    ctx.fill(CGRect(x: 20+x*2, y: (rows.count-1-y)*2, width: 2,height: 2))
                }
            }
        }
        // Small static highlights, not a full-display lighting surface.
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.15).cgColor)
        ctx.fill(CGRect(x: 32,y: 12,width: 6,height: 2))
    }
}

final class DistantSchoolView: NSView {
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setShouldAntialias(false)
        let rows = ["..BBBB...","B.BBBBBB.","BBBBBBBBB","B.BBBBBB.","..BBBB..."]
        ctx.setFillColor(NSColor(calibratedRed: 0.38,green: 0.72,blue: 0.88,alpha: 1).cgColor)
        for (ox,oy) in [(4,22),(30,38),(55,17),(80,33),(108,24)] {
            for (y,row) in rows.enumerated() {
                for (x,ch) in row.enumerated() where ch == "B" {
                    ctx.fill(CGRect(x: ox+x*2,y: oy+y*2,width: 2,height: 2))
                }
            }
        }
    }
}
