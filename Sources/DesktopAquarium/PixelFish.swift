import AppKit

enum Species: String, CaseIterable {
    case goldfish, clownfish, tetra, puffer, axolotl, jellyfish, moonfish
    var rare: Bool { self == .moonfish || self == .jellyfish }
    static func random(rare: Bool = false) -> Species {
        (rare ? allCases.filter { $0.rare } : allCases.filter { !$0.rare }).randomElement()!
    }
    var color: NSColor {
        switch self {
        case .goldfish: return .systemOrange
        case .clownfish: return NSColor(calibratedRed: 1, green: 0.42, blue: 0.15, alpha: 1)
        case .tetra: return .systemCyan
        case .puffer: return .systemYellow
        case .axolotl: return .systemPink
        case .jellyfish: return .systemPurple
        case .moonfish: return NSColor(calibratedRed: 0.65, green: 0.95, blue: 0.85, alpha: 1)
        }
    }
    var art: [String] {
        switch self {
        case .goldfish:
            return ["......OOOO.......",".....OBBBBO......","O...OBHHBBBOO....","OOBBBBBBBBBBBO...","OBBBBBBBBBBWWKO..","OOBBBBBBBBBBBBO..","O...OBBBBBBBBO...",".....OSSSSSOO....","......OOOO......."]
        case .clownfish:
            return [".......OOOO......","......OBWWBO.....","O...OOBBWWBBBO...","OOBBWWBBWWBBBBO..","OBBBWWBBWWBWKO...","OOBBWWBBWWBBBBO..","O...OOBBWWBBO....","......OOOOOO....."]
        case .tetra:
            return ["........OO.......",".....OOOHHOO.....","O..OOBBBBBBBBOO..","OOBBHHHHHHHHWKO..","OBBSSSSSSSSSSBO..","O..OOBBBBBBBOO...","......OOOOOO....."]
        case .puffer:
            return [".......O.O.......",".....OOBBBOO.....","....OBHBBHBBO....","O..OBBBBBBBBBBO..","OOBBBBBBBWWKBO...","OBBBHBBBBBBBBO...","O..OBWWSWWWBO....","....OOWWWOO......","......O.O........"]
        case .axolotl:
            return ["......T...T......",".....TT...TT.....","......OOOOO......","O...OOBBBBBOO....","OOBBBBBBKBBKO....","OBBBBBBBBHBBO....","O...OOOOOOOO.....",".....T....T......","....TT....TT....."]
        case .jellyfish:
            return ["......OOOOO......","....OHHHBBBBO....","...OBBBBBBBBBO...","..OBBBKBBBKBBBO..","..OBBBBBBBBBBBO..","...OOOOOOOOOOO...","....T.T.T.T.T....",".....T.T.T.T.....","....T.T...T.T....",".....T.....T....."]
        case .moonfish:
            return [".......OOO.......",".....OOHHHOO.....","O...OBHBBBHBO....","OOBBBHHBHHBBBO...","OBBBBHBBHHBWKO...","OOBBBHHBHHBBBO...","O...OBHBBBHBO....",".....OOHHHOO.....",".......OOO......."]
        }
    }
}

enum Personality: String, CaseIterable {
    case curious, shy, social, explorer, sleepy
}

struct PixelFish {
    let id = UUID()
    let species: Species
    let personality = Personality.allCases.randomElement()!
    var position: CGPoint
    var velocity = CGPoint(x: CGFloat.random(in: -45...45), y: CGFloat.random(in: -20...20))
    var facingRight = true
    var phase = Double.random(in: 0...6)
    var size: CGFloat
    var meals = 0
    var friend: UUID?
    var panicUntil: Double = 0
    var bornAt: Double
    var lastEgg: Double = 0
    var eggUntil: Double? = nil
    init(position: CGPoint, species: Species, now: Double, baby: Bool = false, eggUntil: Double? = nil) {
        self.position = position
        self.species = species
        self.bornAt = now
        self.size = baby ? 2.4 : 4.8
        self.eggUntil = eggUntil
    }
}
