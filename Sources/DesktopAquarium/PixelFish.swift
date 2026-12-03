import AppKit

enum Species: String, CaseIterable, Codable {
    case goldfish, clownfish, tetra, puffer, axolotl, jellyfish, moonfish, crab, snail, lanternfish
    var rare: Bool { self == .moonfish || self == .jellyfish || self == .lanternfish }
    var nocturnal: Bool { self == .moonfish || self == .lanternfish || self == .jellyfish }
    var crawler: Bool { self == .crab || self == .snail }
    var schools: Bool { self == .tetra || self == .clownfish || self == .goldfish }
    var animationRate: Double {
        switch self {
        case .snail: return 1
        case .crab: return 5
        case .jellyfish: return 2
        case .tetra: return 7
        default: return 4
        }
    }
    static func random(rare: Bool = false) -> Species {
        (rare ? allCases.filter { $0.rare } : allCases.filter { !$0.rare }).randomElement()!
    }
    var color: NSColor {
        switch self {
        case .crab: return .systemRed
        case .snail: return .systemBrown
        case .lanternfish: return .systemIndigo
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
        case .crab:
            return ["OO...........OO..","OBO.........OBO..",".OBO.......OBO...","..OOOOOOOOOOO....","...OBKBBBKBO.....","..OBBBBBBBBBO....","...OOOOOOOOO.....","..T.T.T.T.T.T....",".T.T.T...T.T.T..."]
        case .snail:
            return ["......OOOO.......",".....OBHHBO......","....OBHBBHBO.....","....OBHBBHBO..T.T",".....OBHHBO...OTO","..OOOOOOOOOOOOOKO",".OBBBBBBBBBBBBBBO","..OOOOOOOOOOOOOO."]
        case .lanternfish:
            return [".............H...","............HT...","O.....OOOOOOT....","OO..OOBBBBBBOO...","OBBOBBBBBBBWKO...","OOBBBBBBBBBBBBO..","O...OBBHBHBBBO...",".....OOOOOOOO...."]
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

enum Personality: String, CaseIterable, Codable {
    case curious, shy, social, explorer, sleepy
}

enum FishGene: String, CaseIterable, Codable {
    case natural, golden, pastel, midnight, albino
    func tint(_ original: NSColor) -> NSColor {
        switch self {
        case .natural: return original
        case .golden: return .systemYellow
        case .pastel: return original.blended(withFraction: 0.55, of: .white) ?? original
        case .midnight: return original.blended(withFraction: 0.65, of: .systemIndigo) ?? original
        case .albino: return NSColor(calibratedWhite: 0.94, alpha: 1)
        }
    }
    static func inherited(_ first: FishGene, _ second: FishGene) -> FishGene {
        if Int.random(in: 1...20) == 1 {
            return allCases.filter { $0 != first && $0 != second }.randomElement() ?? .natural
        }
        return Bool.random() ? first : second
    }
}

struct PixelFish: Codable, Identifiable {
    var id = UUID()
    let species: Species
    var personality = Personality.allCases.randomElement()!
    var gene: FishGene = .natural
    var parents: [UUID] = []
    var name = ["Bubbles", "Pebble", "Mochi", "Sunny", "Pip", "Clover", "Miso", "Nori", "Fin", "Bean", "Coral", "Luna"].randomElement()!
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
