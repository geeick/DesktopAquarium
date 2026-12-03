import AppKit
import SpriteKit

final class AquariumScene: SKScene {
    private var nodes: [UUID: SKSpriteNode] = [:]
    private var textures: [UUID: [SKTexture]] = [:]
    let screenFrame: CGRect

    init(screenFrame: CGRect) {
        self.screenFrame = screenFrame
        super.init(size: screenFrame.size)
        backgroundColor = .clear
        scaleMode = .resizeFill
        anchorPoint = .zero
    }

    required init?(coder: NSCoder) { fatalError("Use init(screenFrame:)") }

    func render(fish: [PixelFish], time: TimeInterval) {
        let ids = Set(fish.map(\.id))
        for id in Array(nodes.keys) where !ids.contains(id) {
            nodes.removeValue(forKey: id)?.removeFromParent()
            textures.removeValue(forKey: id)
        }
        for animal in fish {
            if nodes[animal.id] == nil {
                let frames = [animal.makeTexture(frame: 0), animal.makeTexture(frame: 1)]
                textures[animal.id] = frames
                let sprite = SKSpriteNode(texture: frames[0])
                sprite.size = CGSize(width: 17 * animal.size, height: 9 * animal.size)
                addChild(sprite)
                nodes[animal.id] = sprite
            }
            guard let sprite = nodes[animal.id], let frames = textures[animal.id] else { continue }
            sprite.position = CGPoint(x: animal.position.x - screenFrame.minX, y: animal.position.y - screenFrame.minY)
            let right = cos(animal.direction) >= 0
            sprite.xScale = right ? 1 : -1
            sprite.zRotation = sin(animal.direction) * 0.25 * (right ? 1 : -1)
            sprite.texture = frames[Int(time * 5 + Double(animal.phase)) % frames.count]
        }
    }
}
