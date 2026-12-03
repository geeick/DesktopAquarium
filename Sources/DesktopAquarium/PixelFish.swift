import AppKit
import SpriteKit

struct PixelFish {
    let id = UUID()
    var position: CGPoint
    var direction = CGFloat.random(in: 0...(2 * .pi))
    var speed = CGFloat.random(in: 35...85)
    var phase = CGFloat.random(in: 0...(2 * .pi))
    var turnRate = CGFloat.random(in: -0.25...0.25)
    let color = [NSColor.systemOrange, .systemPink, .systemBlue, .systemYellow, .systemTeal, .systemPurple].randomElement() ?? .orange
    let size = CGFloat.random(in: 3...5)

    init(position: CGPoint) { self.position = position }

    func makeTexture(frame: Int) -> SKTexture {
        let patterns = [
            ["......BBBB.......",".....BBBBBBB.....","T...BBBBBBBBBB...","TT.BBBBBBBBBBBB..","TTTBBBBBBBBWBKBB.","TT.BBBBBBBBBBBBB.","T...BBBBBBBBBB...",".....SSSSSS......","......SSS........"],
            ["......BBBB.......",".....BBBBBBB.....","....BBBBBBBBBB...","T..BBBBBBBBBBBB..","TTTBBBBBBBBWBKBB.","T..BBBBBBBBBBBBB.","....BBBBBBBBBB...",".....SSSSSS......","......SSS........"]
        ]
        let pattern = patterns[frame % patterns.count]
        let width = pattern.map { $0.count }.max()!
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: pattern.count, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: width * 4, bitsPerPixel: 32)!
        for (y, row) in pattern.enumerated() {
            let chars = Array(row)
            for x in 0..<width {
                let pixel: NSColor
                switch x < chars.count ? chars[x] : "." {
                case "B": pixel = color
                case "T": pixel = color.blended(withFraction: 0.25, of: .white) ?? color
                case "S": pixel = color.blended(withFraction: 0.25, of: .black) ?? color
                case "W": pixel = .white
                case "K": pixel = .black
                default: pixel = .clear
                }
                bitmap.setColor(pixel, atX: x, y: y)
            }
        }
        let texture = SKTexture(cgImage: bitmap.cgImage!)
        texture.filteringMode = SKTextureFilteringMode.nearest
        return texture
    }
}
