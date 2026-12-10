import AppKit

enum Species: String, CaseIterable, Codable {
    case goldfish, clownfish, tetra, puffer, axolotl, jellyfish, moonfish, crab, snail, lanternfish, angelfish, betta, seahorse
    var rare: Bool { self == .moonfish || self == .jellyfish || self == .lanternfish || self == .seahorse }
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
        case .angelfish: return .systemYellow
        case .betta: return .systemBlue
        case .seahorse: return .systemOrange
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
        case .angelfish: return ["...........T..............","..........THT.............",".........THWHT............","........THWKWHT...........","..TT...OHWKWKWBO..........",".TSTT.OHWKWKWKBBO.........","..TSTOHWKWKWKWBWKO........",".TSTTOBWKWKWKWBBBO........","..TT..OBWKWKWBOO..........",".......OTWKWTO............","........TWKT..............",".........TWT..............","..........TT..............","...........T.............."]
        case .betta: return ["..TTT.....................",".THHHTT........TT.........","THBBBBHTT....THTHT........","THBBSSBBHT..OHHHBOO.......",".THBSSBBHTTOHBBBBBWO......","..THHBBBSSOBBBBBBWKO......",".THBSSBBHTTOBBBBBBBO......","THBBBBBHTT..OSSSBOO.......","THHBBHTT.....TTTT.........",".TTHTT......TT.TT.........","...TT......TT............."]
        case .seahorse: return ["...........TT.............","..........OHHO............",".........OHHBBO...........",".........OHBWKOOO.........","..........OBBBBBO.........","..........OBBOOO..........",".........OBHBO............","........OBHHBO.TT.........","........OBHBBO.THT........",".........OBBBO.TT.........","..........OBBO............","...........OBO............","...........OBO............",".........OOBO.............","........OBOBO.............","........OBBO..............",".........OO..............."]
        case .crab:
            return ["OO...........OO..","OBO.........OBO..",".OBO.......OBO...","..OOOOOOOOOOO....","...OBKBBBKBO.....","..OBBBBBBBBBO....","...OOOOOOOOO.....","..T.T.T.T.T.T....",".T.T.T...T.T.T..."]
        case .snail:
            return ["......OOOO.......",".....OBHHBO......","....OBHBBHBO.....","....OBHBBHBO..T.T",".....OBHHBO...OTO","..OOOOOOOOOOOOOKO",".OBBBBBBBBBBBBBBO","..OOOOOOOOOOOOOO."]
        case .lanternfish:
            return [".............TTTH.........","............T...G.........","...........T..............","..TT......OOHHOO..........",".TSTT...OHHBBBBBOO........","..TSTT.OBBBBBBBBBWO.......",".TSTTOOBBBBBBBBBWKOO......","..TT.OOBBBBBBBBBBBBO......","......OSGBSGBSGBSOO.......","........OOOOOOOO.........."]
        case .goldfish:
            return ["..........OOOO............",".........OHHHBO...........","..TT.....OHHBBBO..........",".THST...OHHBBBBBOO........",".THHST.OHBBBBBBBBBO.......","..TSSSOBBBBBHHBBBBWO......","...TTSOBBBBHHBBBBBWKO.....","..TSSSOBBBBBBBSSBBBBO.....",".THST..OBBBBSSBBBBBO......",".TT.....OOSSSBBBBOO.......","..........OTTSOOO.........","...........TT............."]
        case .clownfish:
            return [".........OOOO.............","........OBBHHOO...........","..OO...OBBWWBBBOO.........",".OBBO.OBBBWOWBBBBO........",".OBBBOBBBWOWBBWWBOO.......","..OBBOBBBWOWBBWWBWKO......",".OBBBOBBBWOWBBWWBBBB......",".OBBO.OBBBWOWBBBBOO.......","..OO...OOBBWWBBOO.........",".........OOOOOO..........."]
        case .tetra:
            return ["..........TT..............",".........THHT.............","..TT....OOOHHOOOO.........",".TSTT.OHHHHHHHHHHO........","..TSTOHHHHHHHHHHHWKO......",".TSTTOBBBBBBBBBBBBBO......","..TT..OSSSSSSSSSSOO.......","........OOOOOOOO..........",".............TT..........."]
        case .puffer:
            return [".........T.T..............",".......TOOOOOT............","......OHHHHHHHO...........","..TT.OHHBHBBHBHO..........",".TSTOBBBBBBHBBBBO.........","..TTOBBHBBBBBWWKO.........","....OBBBBBBBBBBBO.........","....OWWWWWWWWWWBO.........",".....OWWWWWWWWOO..........","......TOOOOOOT............","........T.T..............."]
        case .axolotl:
            return ["...............T.T........","..............TT.TT.......",".............TTHHTT.......","............OOHHHHOO......","..TT.......OBHHHHHHBO.....",".THHTT...OOBBBBBBWBKO.....","..THHHTOOBBBBBBBBBBBO.....","...TTHHBBBBBBBBBBBOO......",".....OOOOOOOOOOOOO........","........TT..TT............",".......TT....TT..........."]
        case .jellyfish:
            return ["..........HHHH............","........HHHHHHHH..........",".......HHBBBBBBHH.........","......HBBBBBBBBBBH........",".....HBBBBBBBBBBBBH.......",".....HBBHBBBBHBBBBH.......",".....HBBBBBBBBBBBBH.......","......HHHHHHHHHHHH........",".......T.T.T.T.T..........",".......T.T.T.T.T..........","........T.T.T.T...........","........T.T.T.T...........",".......T..T..T..T.........",".......T...T....T.........","........T..T...T..........","...........T...T.........."]
        case .moonfish:
            return ["..........TT..............",".........TTTT.............","........OOHHOO............","..TT...OHHHHHHO...........","..TST.OHBBBBBHHO..........","...TTOHBBBBBBBWKO.........","..TSTOHBBBBBBBBBO.........","..TT..OHBBBBBBHO..........",".......OHHHHHOO...........","........OOTTO.............",".........TTT.............."]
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
