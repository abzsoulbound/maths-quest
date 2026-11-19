//
//  ShapeNames.swift
//  Maths Quest
//
//  Feedback batch FB-G: Year 2 Shapes names that are true of the shape in the picture.
//  A typed name is read as an optional describing word ("regular", "equilateral", "right-angled", ...) and a shape
//  word ("square", "rhombus", "polygon", ...), and checked against the shape as it is drawn, measured from its
//  corners, not against a list of words. It is then one of:
//  - right: true, and at least as special as the shape's own name ("square", "regular quadrilateral" for the square,
//    "equilateral triangle" for the triangle). It scores, as the shape's own name always has.
//  - more general: true, but less special than the shape's own name ("rhombus" or "rectangle" for the square,
//    "polygon" for the hexagon, "ellipse" for the circle). It is asked for again, saying yes and why there is a more
//    special name: no score, no sound, no count towards Skip, as for a blank answer.
//  - disputed: it uses a word that people define in different ways (kite, trapezium, trapezoid, isosceles), and it is
//    true by at least one of them. It is asked for again without saying yes or no.
//  - wrong: not true of the shape, or not a name this reads. Marked wrong, as before.
//

import CoreGraphics
import Foundation

/// What can be measured of a drawn shape: a polygon from its corners, or a curve.
struct ShapeFacts: Equatable {
    /// Straight sides. 0 for a curve.
    let sides: Int
    let isCurve: Bool
    let isCircle: Bool
    let sidesEqual: Bool
    let anglesEqual: Bool
    let rightAngles: Int
    /// Pairs of opposite sides that are parallel, for a 4-sided shape: 0, 1 or 2. 0 for anything else.
    let parallelPairs: Int
    /// A 4-sided shape with two separate pairs of equal sides next to each other: a kite, as the word is used by those
    /// who count a rhombus as a kite.
    let hasTwoPairsOfEqualNeighbours: Bool
    /// A triangle with at least two equal sides.
    let hasTwoEqualSides: Bool
    /// A 4-sided shape with a line of symmetry through the middles of two parallel opposite sides.
    let hasMirrorLineThroughParallelSides: Bool

    static let circle = ShapeFacts(sides: 0, isCurve: true, isCircle: true, sidesEqual: false, anglesEqual: false,
                                   rightAngles: 0, parallelPairs: 0, hasTwoPairsOfEqualNeighbours: false,
                                   hasTwoEqualSides: false, hasMirrorLineThroughParallelSides: false)

    /// A curve that is not a circle, such as an ellipse.
    static let otherCurve = ShapeFacts(sides: 0, isCurve: true, isCircle: false, sidesEqual: false, anglesEqual: false,
                                       rightAngles: 0, parallelPairs: 0, hasTwoPairsOfEqualNeighbours: false,
                                       hasTwoEqualSides: false, hasMirrorLineThroughParallelSides: false)

    /// A polygon, measured from its corners in order round the edge, either way round. Lengths and angles that
    /// differ by less than a millionth are taken as equal, so rounding in the drawing doesn't matter.
    init(corners points: [CGPoint]) {
        let n = points.count
        precondition(n >= 3, "A polygon has at least 3 corners")
        let edges = (0..<n).map { i in Self.vector(from: points[i], to: points[(i + 1) % n]) }
        let lengths = edges.map(Self.length)
        let scale = lengths.max() ?? 1
        let lengthTolerance = 1e-6 * scale
        func equalLengths(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= lengthTolerance }

        // The inside angle at each corner, from the turn between the side before and the side after it, measured the
        // same way round as the polygon goes, so an angle over 180° is measured as one.
        let signedArea = (0..<n).reduce(CGFloat(0)) { sum, i in
            sum + Self.cross(Self.vector(from: .zero, to: points[i]), Self.vector(from: .zero, to: points[(i + 1) % n]))
        }
        let direction: CGFloat = signedArea < 0 ? -1 : 1
        let angles = (0..<n).map { i -> CGFloat in
            let before = edges[(i + n - 1) % n], after = edges[i]
            let turn = atan2(Self.cross(before, after), Self.dot(before, after))
            return .pi - direction * turn
        }
        let angleTolerance: CGFloat = 1e-6

        func parallel(_ a: CGVector, _ b: CGVector) -> Bool {
            abs(Self.cross(a, b)) <= 1e-6 * Self.length(a) * Self.length(b)
        }

        sides = n
        isCurve = false
        isCircle = false
        sidesEqual = lengths.allSatisfy { equalLengths($0, lengths[0]) }
        anglesEqual = angles.allSatisfy { abs($0 - angles[0]) <= angleTolerance }
        rightAngles = angles.filter { abs($0 - .pi / 2) <= angleTolerance }.count

        if n == 4 {
            let firstPair = parallel(edges[0], edges[2]), secondPair = parallel(edges[1], edges[3])
            parallelPairs = (firstPair ? 1 : 0) + (secondPair ? 1 : 0)
            hasTwoPairsOfEqualNeighbours = (equalLengths(lengths[0], lengths[1]) && equalLengths(lengths[2], lengths[3]))
                || (equalLengths(lengths[1], lengths[2]) && equalLengths(lengths[3], lengths[0]))
            hasMirrorLineThroughParallelSides = [(0, firstPair), (1, secondPair)].contains { first, isParallel in
                isParallel && Self.isMirrored(points, side: first, tolerance: lengthTolerance)
            }
        } else {
            parallelPairs = 0
            hasTwoPairsOfEqualNeighbours = false
            hasMirrorLineThroughParallelSides = false
        }
        hasTwoEqualSides = n == 3 && (0..<3).contains { equalLengths(lengths[$0], lengths[($0 + 1) % 3]) }
    }

    private init(sides: Int, isCurve: Bool, isCircle: Bool, sidesEqual: Bool, anglesEqual: Bool, rightAngles: Int,
                 parallelPairs: Int, hasTwoPairsOfEqualNeighbours: Bool, hasTwoEqualSides: Bool,
                 hasMirrorLineThroughParallelSides: Bool) {
        self.sides = sides
        self.isCurve = isCurve
        self.isCircle = isCircle
        self.sidesEqual = sidesEqual
        self.anglesEqual = anglesEqual
        self.rightAngles = rightAngles
        self.parallelPairs = parallelPairs
        self.hasTwoPairsOfEqualNeighbours = hasTwoPairsOfEqualNeighbours
        self.hasTwoEqualSides = hasTwoEqualSides
        self.hasMirrorLineThroughParallelSides = hasMirrorLineThroughParallelSides
    }

    var isPolygon: Bool { !isCurve && sides >= 3 }

    /// Whether the line through the middles of side `first` and the side opposite it is a line of symmetry of the
    /// 4-sided shape: each corner of the first side reflects onto a corner of the opposite side.
    private static func isMirrored(_ p: [CGPoint], side first: Int, tolerance: CGFloat) -> Bool {
        let a = p[first], b = p[(first + 1) % 4], c = p[(first + 2) % 4], d = p[(first + 3) % 4]
        let start = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        let end = CGPoint(x: (c.x + d.x) / 2, y: (c.y + d.y) / 2)
        let line = vector(from: start, to: end)
        guard length(line) > tolerance else { return false }
        func reflected(_ point: CGPoint) -> CGPoint {
            let toPoint = vector(from: start, to: point)
            let along = dot(toPoint, line) / dot(line, line)
            let foot = CGPoint(x: start.x + along * line.dx, y: start.y + along * line.dy)
            return CGPoint(x: 2 * foot.x - point.x, y: 2 * foot.y - point.y)
        }
        func same(_ u: CGPoint, _ v: CGPoint) -> Bool { hypot(u.x - v.x, u.y - v.y) <= tolerance }
        return same(reflected(a), b) && same(reflected(d), c)
    }

    private static func vector(from a: CGPoint, to b: CGPoint) -> CGVector { CGVector(dx: b.x - a.x, dy: b.y - a.y) }
    private static func length(_ v: CGVector) -> CGFloat { hypot(v.dx, v.dy) }
    private static func dot(_ u: CGVector, _ v: CGVector) -> CGFloat { u.dx * v.dx + u.dy * v.dy }
    private static func cross(_ u: CGVector, _ v: CGVector) -> CGFloat { u.dx * v.dy - u.dy * v.dx }
}

/// A shape name as typed, after `Year2ShapeQuestion.typedName(_:)`: an optional describing word, then a shape word,
/// optionally followed by "shape" ("a square shape").
struct ShapePhrase: Equatable {
    enum Modifier: String, CaseIterable {
        case regular, irregular, equilateral, rightAngled = "right-angled", isosceles, scalene
    }

    enum Base: String, CaseIterable {
        case triangle, quadrilateral, pentagon, hexagon, heptagon, septagon, octagon, nonagon, decagon, polygon
        case square, rectangle, oblong, rhombus, parallelogram, kite, trapezium, trapezoid
        case circle, ellipse, oval
        case shape, twoDShape = "2D shape", flatShape = "flat shape"

        /// The words a child might be told "shape" is, which say nothing about which shape.
        var isShapeWord: Bool { self == .shape || self == .twoDShape || self == .flatShape }

        var isPolygonWord: Bool {
            switch self {
            case .circle, .ellipse, .oval, .shape, .twoDShape, .flatShape: return false
            default: return true
            }
        }

        /// Words that are defined in different ways. See `ShapeNames.readings(of:on:)`.
        var isDisputed: Bool { self == .kite || self == .trapezium || self == .trapezoid }
    }

    var modifier: Modifier?
    var base: Base

    /// How it is shown and read back to the child: "right-angled square", "2D shape".
    var display: String {
        [modifier?.rawValue, base.rawValue].compactMap { $0 }.joined(separator: " ")
    }

    /// The word that people use in different ways, if the phrase has one.
    var disputedWord: String? {
        if base.isDisputed { return base.rawValue }
        if modifier == .isosceles { return Modifier.isosceles.rawValue }
        return nil
    }

    // MARK: Reading a typed name

    /// Spellings without spaces, as `typedName` gives them, longest first so that "rightangled" isn't read as
    /// "right" followed by "angled".
    private static let modifierSpellings: [(String, Modifier)] = [
        ("right-angled", .rightAngled), ("rightangled", .rightAngled), ("right-angle", .rightAngled),
        ("rightangle", .rightAngled), ("equilateral", .equilateral), ("irregular", .irregular),
        ("isosceles", .isosceles), ("regular", .regular), ("scalene", .scalene), ("right", .rightAngled)
    ]

    private static let baseSpellings: [(String, Base)] = Base.allCases.filter { !$0.isShapeWord }.map { ($0.rawValue, $0) }
        + [("shape", .shape), ("2dshape", .twoDShape), ("2-dshape", .twoDShape), ("flatshape", .flatShape)]

    /// The phrase in a name as `Year2ShapeQuestion.typedName(_:)` gives it, or nil if it isn't one this reads:
    /// misspellings, plurals, "the square", "6 sided shape", a describing word with "shape" alone, and anything else.
    init?(typedName name: String) {
        for (spelling, modifier) in Self.modifierSpellings where name.hasPrefix(spelling) {
            if let base = Self.base(in: name.dropFirst(spelling.count)), Self.fits(modifier, base) {
                self.init(modifier: modifier, base: base)
                return
            }
        }
        guard let base = Self.base(in: Substring(name)) else { return nil }
        self.init(modifier: nil, base: base)
    }

    init(modifier: Modifier? = nil, base: Base) {
        self.modifier = modifier
        self.base = base
    }

    /// A shape word on its own, or a named shape followed by "shape": "square" or "squareshape", but not
    /// "shapeshape".
    private static func base(in text: Substring) -> Base? {
        for (spelling, base) in baseSpellings {
            if text == spelling || (!base.isShapeWord && text == spelling + "shape") {
                return base
            }
        }
        return nil
    }

    /// Which describing words go with which shape words: "regular", "irregular", "equilateral" and "right-angled"
    /// with polygons, "isosceles" with triangles and trapeziums, "scalene" with triangles.
    private static func fits(_ modifier: Modifier, _ base: Base) -> Bool {
        switch modifier {
        case .regular, .irregular, .equilateral, .rightAngled: return base.isPolygonWord
        case .isosceles: return [.triangle, .trapezium, .trapezoid].contains(base)
        case .scalene: return base == .triangle
        }
    }
}

/// What a typed shape name says about the shape in the picture. See the top of this file.
enum ShapeNameVerdict: Equatable {
    case right
    case moreGeneral(ShapePhrase, ShapeNames.Reason)
    case disputed(word: String)
    case wrong
}

enum ShapeNames {
    /// Why a true name is less special than the shape's own name, which decides what the message says.
    enum Reason: Equatable {
        /// A 4-sided shape with equal sides ("rhombus"), when the shape's own name also has 4 right angles.
        case rightAngles
        /// A 4-sided shape with 4 right angles ("rectangle"), when the shape's own name also has equal sides.
        case equalSides
        /// A curve ("ellipse"), or "shape", when the shape is a circle.
        case curve
        /// Anything else: "quadrilateral", "polygon", "shape".
        case sidesAndCorners
    }

    /// What can be known for certain about a shape from its name alone.
    enum Fact: Hashable {
        case polygon, sides(Int), curve, circle, sidesEqual, anglesEqual, allRightAngles, someRightAngle,
             twoParallelPairs
    }

    static func verdict(onTypedName name: String, of facts: ShapeFacts, ownName: ShapePhrase.Base) -> ShapeNameVerdict {
        guard let phrase = ShapePhrase(typedName: name) else { return .wrong }
        return verdict(on: phrase, of: facts, ownName: ownName)
    }

    static func verdict(on phrase: ShapePhrase, of facts: ShapeFacts, ownName: ShapePhrase.Base) -> ShapeNameVerdict {
        let readings = readings(of: phrase, on: facts)
        guard readings.contains(true) else { return .wrong }
        if let word = phrase.disputedWord {
            return .disputed(word: word)
        }
        let known = closure(of: guaranteed(by: phrase))
        let wanted = closure(of: guaranteed(by: ShapePhrase(base: ownName)))
        guard !wanted.isSubset(of: known) else { return .right }
        return .moreGeneral(phrase, reason(known: known, wanted: wanted))
    }

    /// Whether the phrase is true of the shape, by each way its words are defined. A phrase without a disputed word
    /// has one reading. "Kite": two separate pairs of equal sides next to each other, with or without "and not a
    /// rhombus". "Trapezium": at least one pair of parallel sides, or exactly one. "Trapezoid": those two, or, in
    /// older British use, none. "Isosceles triangle": at least two equal sides, or exactly two. "Isosceles
    /// trapezium": a line of symmetry through the middles of its parallel sides, with or without "and not a
    /// parallelogram".
    static func readings(of phrase: ShapePhrase, on f: ShapeFacts) -> [Bool] {
        let quad = f.isPolygon && f.sides == 4
        let base: [Bool]
        switch phrase.base {
        case .triangle: base = [f.isPolygon && f.sides == 3]
        case .quadrilateral: base = [quad]
        case .pentagon: base = [f.isPolygon && f.sides == 5]
        case .hexagon: base = [f.isPolygon && f.sides == 6]
        case .heptagon, .septagon: base = [f.isPolygon && f.sides == 7]
        case .octagon: base = [f.isPolygon && f.sides == 8]
        case .nonagon: base = [f.isPolygon && f.sides == 9]
        case .decagon: base = [f.isPolygon && f.sides == 10]
        case .polygon: base = [f.isPolygon]
        case .square: base = [quad && f.sidesEqual && f.rightAngles == 4]
        case .rectangle: base = [quad && f.rightAngles == 4]
        case .oblong: base = [quad && f.rightAngles == 4 && !f.sidesEqual]
        case .rhombus: base = [quad && f.sidesEqual]
        case .parallelogram: base = [quad && f.parallelPairs == 2]
        case .kite: base = [quad && f.hasTwoPairsOfEqualNeighbours, quad && f.hasTwoPairsOfEqualNeighbours && !f.sidesEqual]
        case .trapezium: base = [quad && f.parallelPairs >= 1, quad && f.parallelPairs == 1]
        case .trapezoid: base = [quad && f.parallelPairs >= 1, quad && f.parallelPairs == 1, quad && f.parallelPairs == 0]
        case .circle: base = [f.isCircle]
        case .ellipse: base = [f.isCurve]
        case .oval: base = [f.isCurve && !f.isCircle]
        case .shape, .twoDShape, .flatShape: base = [true]
        }
        let modifier: [Bool]
        switch phrase.modifier {
        case nil: modifier = [true]
        case .regular: modifier = [f.isPolygon && f.sidesEqual && f.anglesEqual]
        case .irregular: modifier = [f.isPolygon && !(f.sidesEqual && f.anglesEqual)]
        case .equilateral: modifier = [f.isPolygon && f.sidesEqual]
        case .rightAngled: modifier = [f.isPolygon && f.rightAngles >= 1]
        case .scalene: modifier = [f.isPolygon && f.sides == 3 && !f.hasTwoEqualSides]
        case .isosceles:
            if phrase.base == .triangle {
                modifier = [f.hasTwoEqualSides, f.hasTwoEqualSides && !f.sidesEqual]
            } else {
                modifier = [f.hasMirrorLineThroughParallelSides, f.hasMirrorLineThroughParallelSides && f.parallelPairs != 2]
            }
        }
        return base.flatMap { b in modifier.map { m in b && m } }
    }

    /// What the words promise about any shape they are true of. Disputed words promise only what every reading does.
    static func guaranteed(by phrase: ShapePhrase) -> Set<Fact> {
        var facts: Set<Fact>
        switch phrase.base {
        case .triangle: facts = [.polygon, .sides(3)]
        case .quadrilateral, .kite, .trapezium, .trapezoid: facts = [.polygon, .sides(4)]
        case .pentagon: facts = [.polygon, .sides(5)]
        case .hexagon: facts = [.polygon, .sides(6)]
        case .heptagon, .septagon: facts = [.polygon, .sides(7)]
        case .octagon: facts = [.polygon, .sides(8)]
        case .nonagon: facts = [.polygon, .sides(9)]
        case .decagon: facts = [.polygon, .sides(10)]
        case .polygon: facts = [.polygon]
        case .square: facts = [.polygon, .sides(4), .sidesEqual, .allRightAngles]
        case .rectangle, .oblong: facts = [.polygon, .sides(4), .allRightAngles]
        case .rhombus: facts = [.polygon, .sides(4), .sidesEqual]
        case .parallelogram: facts = [.polygon, .sides(4), .twoParallelPairs]
        case .circle: facts = [.curve, .circle]
        case .ellipse, .oval: facts = [.curve]
        case .shape, .twoDShape, .flatShape: facts = []
        }
        switch phrase.modifier {
        case nil: break
        case .regular: facts.formUnion([.polygon, .sidesEqual, .anglesEqual])
        case .irregular, .isosceles, .scalene: facts.insert(.polygon)
        case .equilateral: facts.formUnion([.polygon, .sidesEqual])
        case .rightAngled: facts.formUnion([.polygon, .someRightAngle])
        }
        return facts
    }

    /// Everything that follows from the facts, by these rules, each true of every polygon:
    /// - a triangle with equal sides has equal angles, and one with equal angles has equal sides;
    /// - a 4-sided shape with equal angles has 4 right angles, since its angles add up to 360°;
    /// - a 4-sided shape with 4 right angles has equal angles and two pairs of parallel sides;
    /// - a 4-sided shape with equal sides (a rhombus) has two pairs of parallel sides;
    /// - a shape with two pairs of parallel sides (a parallelogram) and one right angle has 4 right angles;
    /// - 4 right angles include a right angle; a circle is a curve.
    static func closure(of start: Set<Fact>) -> Set<Fact> {
        var facts = start
        while true {
            let before = facts.count
            if facts.contains(.sides(3)) && facts.contains(.sidesEqual) { facts.insert(.anglesEqual) }
            if facts.contains(.sides(3)) && facts.contains(.anglesEqual) { facts.insert(.sidesEqual) }
            if facts.contains(.sides(4)) && facts.contains(.anglesEqual) { facts.insert(.allRightAngles) }
            if facts.contains(.sides(4)) && facts.contains(.allRightAngles) {
                facts.formUnion([.anglesEqual, .twoParallelPairs])
            }
            if facts.contains(.sides(4)) && facts.contains(.sidesEqual) { facts.insert(.twoParallelPairs) }
            if facts.contains(.twoParallelPairs) && facts.contains(.someRightAngle) { facts.insert(.allRightAngles) }
            if facts.contains(.allRightAngles) { facts.insert(.someRightAngle) }
            if facts.contains(.circle) { facts.insert(.curve) }
            if facts.count == before { return facts }
        }
    }

    private static func reason(known: Set<Fact>, wanted: Set<Fact>) -> Reason {
        if wanted.contains(.circle) { return .curve }
        if known.contains(.sides(4)) && known.contains(.sidesEqual)
            && wanted.contains(.allRightAngles) && !known.contains(.allRightAngles) {
            return .rightAngles
        }
        if known.contains(.sides(4)) && known.contains(.allRightAngles)
            && wanted.contains(.sidesEqual) && !known.contains(.sidesEqual) {
            return .equalSides
        }
        return .sidesAndCorners
    }

    // MARK: Messages

    /// The message for a name that is asked for again, or nil for one that is marked right or wrong. Owner-approved
    /// wording (feedback report v6, Option A), written for Year 2. None of them names the shape's own name.
    static func askedAgainMessage(for verdict: ShapeNameVerdict) -> AskedAgainMessage? {
        switch verdict {
        case .right, .wrong:
            return nil
        case let .moreGeneral(phrase, reason):
            let article = "aeiou".contains(phrase.display.first ?? "x") ? "an" : "a"
            return AskedAgainMessage(message: SpokenText("Yes, it is \(article) \(phrase.display)!"),
                                     detail: detail(for: reason))
        case let .disputed(word):
            return AskedAgainMessage(message: SpokenText("People use the word \(word) in different ways."),
                                     detail: SpokenText("Look at its sides and corners. What is its special name?"))
        }
    }

    private static func detail(for reason: Reason) -> SpokenText {
        switch reason {
        case .rightAngles:
            return SpokenText("It has a more special name too, because all 4 corners are right angles. What is it?")
        case .equalSides:
            return SpokenText("It has a more special name too, because all 4 sides are the same length. What is it?")
        case .curve:
            return SpokenText("It has a more special name too. What is it?")
        case .sidesAndCorners:
            return SpokenText("It has a more special name too. Look at its sides and corners. What is it?")
        }
    }
}

#if DEBUG
/// Names the first Shapes question for a UI test (FB-G corrections), so that a test of one shape needn't open Shapes
/// again and again until that shape comes up. It works only in a launch for UI testing, with
/// `UITestFirestore.launchArgument`, and only for the first question: every question after it is random, as is the
/// first in every other launch. In Mixed 10 (FB-I) each Shapes question is a new screen's first, so each is named.
/// Release builds don't contain this.
enum UITestShapesQuestion {
    /// Followed by the question, such as "name:square", "sides:hexagon" or "corners:circle".
    static let argument = "-MathsQuestShapesQuestion"

    /// The question the launch arguments name, or nil, for a random one.
    static func question(forLaunchArguments arguments: [String]) -> Year2ShapeQuestion? {
        guard arguments.contains(UITestFirestore.launchArgument), let index = arguments.firstIndex(of: argument),
              arguments.indices.contains(index + 1) else { return nil }
        return question(named: arguments[index + 1])
    }

    /// "name:square" and the like, or nil for anything else.
    static func question(named value: String) -> Year2ShapeQuestion? {
        let parts = value.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 2, let kind = kinds[parts[0]],
              let figureIndex = Year2ShapeQuestion.figures.firstIndex(where: { $0.name == parts[1] }) else { return nil }
        return Year2ShapeQuestion(kind: kind, figureIndex: figureIndex)
    }

    private static let kinds: [String: Year2ShapeQuestion.Kind] = ["sides": .sides, "corners": .corners, "name": .name]
}
#endif
