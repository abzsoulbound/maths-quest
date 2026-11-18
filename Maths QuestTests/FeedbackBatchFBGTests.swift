//
//  FeedbackBatchFBGTests.swift
//  Maths QuestTests
//
//  User feedback, batch FB-G: Year 2 Shapes names that are true of the shape in the picture.
//  - A name that is true and at least as special as the shape's own name is right: "square", "regular hexagon",
//    "equilateral triangle". The shape's own name is right, as before.
//  - A name that is true but less special is asked for again, saying yes and why: "rhombus" or "rectangle" for the
//    square, "polygon" for the hexagon, "ellipse" for the circle.
//  - A name with a word that people define in different ways (kite, trapezium, trapezoid, isosceles) is asked for
//    again without saying yes or no, when it is true by at least one of the ways.
//  - Anything else is wrong, as before.
//  Asking again scores nothing, plays no sound and doesn't count towards Skip, as for a blank answer.
//
//  The expected results come from a separate Python oracle (oracle2.py, kept with the FB-G evidence), which measures
//  the shapes in different ways (angles by acos with an inside-the-shape test, parallel sides by direction, a kite by
//  reflecting in a diagonal, an isosceles trapezium by equal diagonals) and decides how special a name is by trying it
//  on 33 example shapes, rather than from facts that the words promise. It shares only the policy: which words are
//  read, which go together, which are disputed, and the owner-approved wording. Its output files have these SHA-256
//  sums: grid.txt 7971d35a…e0fb51, facts.txt d45659e5…9963f, truth.txt ee8e8fe0…ba3fec.
//

import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Maths_Quest

// MARK: - The oracle's results

private enum FBGOracle {
    /// The oracle's words, in its order. "" is no describing word.
    static let modifiers = ["", "regular", "irregular", "equilateral", "right-angled", "isosceles", "scalene"]
    static let bases = ["triangle", "quadrilateral", "pentagon", "hexagon", "heptagon", "septagon", "octagon", "nonagon",
                        "decagon", "polygon", "square", "rectangle", "oblong", "rhombus", "parallelogram", "kite",
                        "trapezium", "trapezoid", "circle", "ellipse", "oval", "shape", "2D shape", "flat shape"]
    static let figures = ["circle", "triangle", "square", "pentagon", "hexagon", "octagon"]

    struct Expected: Equatable {
        /// "right", "wrong", "general:<reason>" or "disputed:<word>".
        var outcome: String
        var headline = ""
        var detail = ""
    }

    /// Every figure, describing word and shape word that the oracle doesn't mark wrong, from its grid.txt of
    /// 6 × 7 × 24 = 1,008 rows: figure|phrase|outcome|headline|detail. Every other row of the grid is wrong.
    static let notWrong = """
        circle|circle|right||
        circle|ellipse|general:curve|Yes, it is an ellipse!|It has a more special name too. What is it?
        circle|shape|general:curve|Yes, it is a shape!|It has a more special name too. What is it?
        circle|2D shape|general:curve|Yes, it is a 2D shape!|It has a more special name too. What is it?
        circle|flat shape|general:curve|Yes, it is a flat shape!|It has a more special name too. What is it?
        triangle|triangle|right||
        triangle|polygon|general:sidesAndCorners|Yes, it is a polygon!|It has a more special name too. Look at its sides and corners. What is it?
        triangle|shape|general:sidesAndCorners|Yes, it is a shape!|It has a more special name too. Look at its sides and corners. What is it?
        triangle|2D shape|general:sidesAndCorners|Yes, it is a 2D shape!|It has a more special name too. Look at its sides and corners. What is it?
        triangle|flat shape|general:sidesAndCorners|Yes, it is a flat shape!|It has a more special name too. Look at its sides and corners. What is it?
        triangle|regular triangle|right||
        triangle|regular polygon|general:sidesAndCorners|Yes, it is a regular polygon!|It has a more special name too. Look at its sides and corners. What is it?
        triangle|equilateral triangle|right||
        triangle|equilateral polygon|general:sidesAndCorners|Yes, it is an equilateral polygon!|It has a more special name too. Look at its sides and corners. What is it?
        triangle|isosceles triangle|disputed:isosceles|People use the word isosceles in different ways.|Look at its sides and corners. What is its special name?
        square|quadrilateral|general:sidesAndCorners|Yes, it is a quadrilateral!|It has a more special name too. Look at its sides and corners. What is it?
        square|polygon|general:sidesAndCorners|Yes, it is a polygon!|It has a more special name too. Look at its sides and corners. What is it?
        square|square|right||
        square|rectangle|general:equalSides|Yes, it is a rectangle!|It has a more special name too, because all 4 sides are the same length. What is it?
        square|rhombus|general:rightAngles|Yes, it is a rhombus!|It has a more special name too, because all 4 corners are right angles. What is it?
        square|parallelogram|general:sidesAndCorners|Yes, it is a parallelogram!|It has a more special name too. Look at its sides and corners. What is it?
        square|kite|disputed:kite|People use the word kite in different ways.|Look at its sides and corners. What is its special name?
        square|trapezium|disputed:trapezium|People use the word trapezium in different ways.|Look at its sides and corners. What is its special name?
        square|trapezoid|disputed:trapezoid|People use the word trapezoid in different ways.|Look at its sides and corners. What is its special name?
        square|shape|general:sidesAndCorners|Yes, it is a shape!|It has a more special name too. Look at its sides and corners. What is it?
        square|2D shape|general:sidesAndCorners|Yes, it is a 2D shape!|It has a more special name too. Look at its sides and corners. What is it?
        square|flat shape|general:sidesAndCorners|Yes, it is a flat shape!|It has a more special name too. Look at its sides and corners. What is it?
        square|regular quadrilateral|right||
        square|regular polygon|general:sidesAndCorners|Yes, it is a regular polygon!|It has a more special name too. Look at its sides and corners. What is it?
        square|regular square|right||
        square|regular rectangle|right||
        square|regular rhombus|right||
        square|regular parallelogram|right||
        square|regular kite|disputed:kite|People use the word kite in different ways.|Look at its sides and corners. What is its special name?
        square|regular trapezium|disputed:trapezium|People use the word trapezium in different ways.|Look at its sides and corners. What is its special name?
        square|regular trapezoid|disputed:trapezoid|People use the word trapezoid in different ways.|Look at its sides and corners. What is its special name?
        square|equilateral quadrilateral|general:rightAngles|Yes, it is an equilateral quadrilateral!|It has a more special name too, because all 4 corners are right angles. What is it?
        square|equilateral polygon|general:sidesAndCorners|Yes, it is an equilateral polygon!|It has a more special name too. Look at its sides and corners. What is it?
        square|equilateral square|right||
        square|equilateral rectangle|right||
        square|equilateral rhombus|general:rightAngles|Yes, it is an equilateral rhombus!|It has a more special name too, because all 4 corners are right angles. What is it?
        square|equilateral parallelogram|general:rightAngles|Yes, it is an equilateral parallelogram!|It has a more special name too, because all 4 corners are right angles. What is it?
        square|equilateral kite|disputed:kite|People use the word kite in different ways.|Look at its sides and corners. What is its special name?
        square|equilateral trapezium|disputed:trapezium|People use the word trapezium in different ways.|Look at its sides and corners. What is its special name?
        square|equilateral trapezoid|disputed:trapezoid|People use the word trapezoid in different ways.|Look at its sides and corners. What is its special name?
        square|right-angled quadrilateral|general:sidesAndCorners|Yes, it is a right-angled quadrilateral!|It has a more special name too. Look at its sides and corners. What is it?
        square|right-angled polygon|general:sidesAndCorners|Yes, it is a right-angled polygon!|It has a more special name too. Look at its sides and corners. What is it?
        square|right-angled square|right||
        square|right-angled rectangle|general:equalSides|Yes, it is a right-angled rectangle!|It has a more special name too, because all 4 sides are the same length. What is it?
        square|right-angled rhombus|right||
        square|right-angled parallelogram|general:equalSides|Yes, it is a right-angled parallelogram!|It has a more special name too, because all 4 sides are the same length. What is it?
        square|right-angled kite|disputed:kite|People use the word kite in different ways.|Look at its sides and corners. What is its special name?
        square|right-angled trapezium|disputed:trapezium|People use the word trapezium in different ways.|Look at its sides and corners. What is its special name?
        square|right-angled trapezoid|disputed:trapezoid|People use the word trapezoid in different ways.|Look at its sides and corners. What is its special name?
        square|isosceles trapezium|disputed:trapezium|People use the word trapezium in different ways.|Look at its sides and corners. What is its special name?
        square|isosceles trapezoid|disputed:trapezoid|People use the word trapezoid in different ways.|Look at its sides and corners. What is its special name?
        pentagon|pentagon|right||
        pentagon|polygon|general:sidesAndCorners|Yes, it is a polygon!|It has a more special name too. Look at its sides and corners. What is it?
        pentagon|shape|general:sidesAndCorners|Yes, it is a shape!|It has a more special name too. Look at its sides and corners. What is it?
        pentagon|2D shape|general:sidesAndCorners|Yes, it is a 2D shape!|It has a more special name too. Look at its sides and corners. What is it?
        pentagon|flat shape|general:sidesAndCorners|Yes, it is a flat shape!|It has a more special name too. Look at its sides and corners. What is it?
        pentagon|regular pentagon|right||
        pentagon|regular polygon|general:sidesAndCorners|Yes, it is a regular polygon!|It has a more special name too. Look at its sides and corners. What is it?
        pentagon|equilateral pentagon|right||
        pentagon|equilateral polygon|general:sidesAndCorners|Yes, it is an equilateral polygon!|It has a more special name too. Look at its sides and corners. What is it?
        hexagon|hexagon|right||
        hexagon|polygon|general:sidesAndCorners|Yes, it is a polygon!|It has a more special name too. Look at its sides and corners. What is it?
        hexagon|shape|general:sidesAndCorners|Yes, it is a shape!|It has a more special name too. Look at its sides and corners. What is it?
        hexagon|2D shape|general:sidesAndCorners|Yes, it is a 2D shape!|It has a more special name too. Look at its sides and corners. What is it?
        hexagon|flat shape|general:sidesAndCorners|Yes, it is a flat shape!|It has a more special name too. Look at its sides and corners. What is it?
        hexagon|regular hexagon|right||
        hexagon|regular polygon|general:sidesAndCorners|Yes, it is a regular polygon!|It has a more special name too. Look at its sides and corners. What is it?
        hexagon|equilateral hexagon|right||
        hexagon|equilateral polygon|general:sidesAndCorners|Yes, it is an equilateral polygon!|It has a more special name too. Look at its sides and corners. What is it?
        octagon|octagon|right||
        octagon|polygon|general:sidesAndCorners|Yes, it is a polygon!|It has a more special name too. Look at its sides and corners. What is it?
        octagon|shape|general:sidesAndCorners|Yes, it is a shape!|It has a more special name too. Look at its sides and corners. What is it?
        octagon|2D shape|general:sidesAndCorners|Yes, it is a 2D shape!|It has a more special name too. Look at its sides and corners. What is it?
        octagon|flat shape|general:sidesAndCorners|Yes, it is a flat shape!|It has a more special name too. Look at its sides and corners. What is it?
        octagon|regular octagon|right||
        octagon|regular polygon|general:sidesAndCorners|Yes, it is a regular polygon!|It has a more special name too. Look at its sides and corners. What is it?
        octagon|equilateral octagon|right||
        octagon|equilateral polygon|general:sidesAndCorners|Yes, it is an equilateral polygon!|It has a more special name too. Look at its sides and corners. What is it?
        """

    /// Every polygon in the oracle's example shapes, as it measured them: name|corners|equal sides|equal angles|
    /// right angles|parallel pairs|kite|two equal sides (a triangle)|isosceles trapezium|corners as x,y;x,y;…
    static let measured = """
        drawn triangle|3|true|true|0|0|false|true|false|50.0,0.0;93.30127018922194,75.0;6.698729810778076,75.00000000000001
        drawn square|4|true|true|4|2|true|false|true|50.0,0.0;100.0,50.0;50.0,100.0;0.0,50.00000000000001
        drawn pentagon|5|true|true|0|0|false|false|false|50.0,0.0;97.55282581475768,34.54915028125263;79.38926261462366,90.45084971874738;20.61073738537635,90.45084971874738;2.447174185242318,34.549150281252636
        drawn hexagon|6|true|true|0|0|false|false|false|50.0,0.0;93.30127018922192,25.0;93.30127018922194,75.0;50.0,100.0;6.698729810778076,75.00000000000001;6.6987298107780475,25.000000000000032
        drawn octagon|8|true|true|0|0|false|false|false|50.0,0.0;85.35533905932738,14.64466094067263;100.0,50.0;85.35533905932738,85.35533905932738;50.0,100.0;14.64466094067263,85.35533905932738;0.0,50.00000000000001;14.644660940672615,14.64466094067263
        scalene|3|false|false|0|0|false|true|false|0,0;5,0;1,3
        right isosceles|3|false|false|1|0|false|true|false|0,0;4,0;0,4
        right scalene|3|false|false|1|0|false|false|false|0,0;4,0;0,3
        isosceles|3|false|false|0|0|false|true|false|0,0;4,0;2,6
        obtuse isosceles|3|false|false|0|0|false|true|false|0,0;10,0;5,1
        oblong|4|false|true|4|2|false|false|true|0,0;6,0;6,3;0,3
        tilted square|4|true|true|4|2|true|false|true|0,0;4,3;1,7;-3,4
        tilted oblong|4|false|true|4|2|false|false|true|0,0;8,6;5,10;-3,4
        rhombus|4|true|false|0|2|true|false|false|0,0;5,0;8,4;3,4
        parallelogram|4|false|false|0|2|false|false|false|0,0;6,0;8,3;2,3
        kite|4|false|false|1|0|true|false|false|0,0;2,-2;6,0;2,2
        dart|4|false|false|0|0|true|false|false|0,0;3,1;6,0;3,4
        isosceles trapezium|4|false|false|0|1|false|false|true|0,0;8,0;6,3;2,3
        trapezium|4|false|false|0|1|false|false|false|0,0;8,0;5,3;1,3
        right trapezium|4|false|false|2|1|false|false|false|0,0;6,0;4,3;0,3
        one right angle|4|false|false|1|0|false|false|false|0,0;4,0;5,3;0,2
        irregular quad|4|false|false|0|0|false|false|false|0,0;7,1;5,4;1,3
        irregular pentagon|5|false|false|0|0|false|false|false|0,0;4,0;5,3;2,5;-1,3
        house pentagon|5|false|false|3|0|false|false|false|0,0;4,0;4,3;2,5;0,3
        irregular hexagon|6|false|false|1|0|false|false|false|0,0;4,0;6,2;4,5;0,4;-2,2
        L hexagon|6|false|false|5|0|false|false|false|0,0;4,0;4,2;2,2;2,4;0,4
        equilateral hexagon|6|true|false|2|0|false|false|false|0,0;2,0;3.414213562373095,1.4142135623730951;2,2.8284271247461903;0,2.8284271247461903;-1.4142135623730951,1.4142135623730951
        irregular octagon|8|false|false|0|0|false|false|false|0,0;3,0;5,1;6,4;4,6;1,6;-1,4;-1,1
        regular heptagon|7|true|true|0|0|false|false|false|50.0,0.0;89.0915741234015,18.825509907063324;98.74639560909118,61.126046697815724;71.69418695587791,95.04844339512096;28.305813044122097,95.04844339512096;1.2536043909088193,61.126046697815724;10.908425876598507,18.82550990706333
        regular nonagon|9|true|true|0|0|false|false|false|50.0,0.0;82.13938048432698,11.697777844051096;99.2403876506104,41.31759111665348;93.30127018922194,75.0;67.10100716628344,96.98463103929541;32.89899283371656,96.98463103929542;6.698729810778076,75.00000000000001;0.7596123493895917,41.3175911166535;17.86061951567303,11.697777844051103
        regular decagon|10|true|true|0|0|false|false|false|50.0,0.0;79.38926261462366,9.54915028125263;97.55282581475768,34.54915028125263;97.55282581475768,65.45084971874736;79.38926261462366,90.45084971874738;50.0,100.0;20.61073738537635,90.45084971874738;2.447174185242325,65.45084971874738;2.447174185242318,34.549150281252636;20.61073738537634,9.549150281252636
        """

    /// Every example shape × every phrase whose words go together: 0 false by every way the words are defined, 1 true
    /// by every way, 2 true by some ways only. The first line is the phrases, in order.
    static let truth = """
        triangle|quadrilateral|pentagon|hexagon|heptagon|septagon|octagon|nonagon|decagon|polygon|square|rectangle|oblong|rhombus|parallelogram|kite|trapezium|trapezoid|circle|ellipse|oval|shape|2D shape|flat shape|regular triangle|regular quadrilateral|regular pentagon|regular hexagon|regular heptagon|regular septagon|regular octagon|regular nonagon|regular decagon|regular polygon|regular square|regular rectangle|regular oblong|regular rhombus|regular parallelogram|regular kite|regular trapezium|regular trapezoid|irregular triangle|irregular quadrilateral|irregular pentagon|irregular hexagon|irregular heptagon|irregular septagon|irregular octagon|irregular nonagon|irregular decagon|irregular polygon|irregular square|irregular rectangle|irregular oblong|irregular rhombus|irregular parallelogram|irregular kite|irregular trapezium|irregular trapezoid|equilateral triangle|equilateral quadrilateral|equilateral pentagon|equilateral hexagon|equilateral heptagon|equilateral septagon|equilateral octagon|equilateral nonagon|equilateral decagon|equilateral polygon|equilateral square|equilateral rectangle|equilateral oblong|equilateral rhombus|equilateral parallelogram|equilateral kite|equilateral trapezium|equilateral trapezoid|right-angled triangle|right-angled quadrilateral|right-angled pentagon|right-angled hexagon|right-angled heptagon|right-angled septagon|right-angled octagon|right-angled nonagon|right-angled decagon|right-angled polygon|right-angled square|right-angled rectangle|right-angled oblong|right-angled rhombus|right-angled parallelogram|right-angled kite|right-angled trapezium|right-angled trapezoid|isosceles triangle|isosceles trapezium|isosceles trapezoid|scalene triangle
        drawn circle|0000000000000000001101110000000000000000000000000000000000000000000000000000000000000000000000000000
        drawn triangle|1000000001000000000001111000000001000000000000000000000000001000000001000000000000000000000000002000
        drawn square|0100000001110112220001110100000001110112220000000000000000000100000001110112220100000001110112220220
        drawn pentagon|0010000001000000000001110010000001000000000000000000000000000010000001000000000000000000000000000000
        drawn hexagon|0001000001000000000001110001000001000000000000000000000000000001000001000000000000000000000000000000
        drawn octagon|0000001001000000000001110000001001000000000000000000000000000000001001000000000000000000000000000000
        scalene|1000000001000000000001110000000000000000001000000001000000000000000000000000000000000000000000001000
        right isosceles|1000000001000000000001110000000000000000001000000001000000000000000000000000001000000001000000001000
        right scalene|1000000001000000000001110000000000000000001000000001000000000000000000000000001000000001000000000001
        isosceles|1000000001000000000001110000000000000000001000000001000000000000000000000000000000000000000000001000
        obtuse isosceles|1000000001000000000001110000000000000000001000000001000000000000000000000000000000000000000000001000
        oblong|0100000001011010220001110000000000000000000100000001011010220000000000000000000100000001011010220220
        tilted square|0100000001110112220001110100000001110112220000000000000000000100000001110112220100000001110112220220
        tilted oblong|0100000001011010220001110000000000000000000100000001011010220000000000000000000100000001011010220220
        rhombus|0100000001000112220001110000000000000000000100000001000112220100000001000112220000000000000000000000
        parallelogram|0100000001000010220001110000000000000000000100000001000010220000000000000000000000000000000000000000
        kite|0100000001000001020001110000000000000000000100000001000001020000000000000000000100000001000001020000
        dart|0100000001000001020001110000000000000000000100000001000001020000000000000000000000000000000000000000
        isosceles trapezium|0100000001000000120001110000000000000000000100000001000000120000000000000000000000000000000000000120
        trapezium|0100000001000000120001110000000000000000000100000001000000120000000000000000000000000000000000000000
        right trapezium|0100000001000000120001110000000000000000000100000001000000120000000000000000000100000001000000120000
        one right angle|0100000001000000020001110000000000000000000100000001000000020000000000000000000100000001000000020000
        irregular quad|0100000001000000020001110000000000000000000100000001000000020000000000000000000000000000000000000000
        irregular pentagon|0010000001000000000001110000000000000000000010000001000000000000000000000000000000000000000000000000
        house pentagon|0010000001000000000001110000000000000000000010000001000000000000000000000000000010000001000000000000
        irregular hexagon|0001000001000000000001110000000000000000000001000001000000000000000000000000000001000001000000000000
        L hexagon|0001000001000000000001110000000000000000000001000001000000000000000000000000000001000001000000000000
        equilateral hexagon|0001000001000000000001110000000000000000000001000001000000000001000001000000000001000001000000000000
        irregular octagon|0000001001000000000001110000000000000000000000001001000000000000000000000000000000000000000000000000
        regular heptagon|0000110001000000000001110000110001000000000000000000000000000000110001000000000000000000000000000000
        regular nonagon|0000000101000000000001110000000101000000000000000000000000000000000101000000000000000000000000000000
        regular decagon|0000000011000000000001110000000011000000000000000000000000000000000011000000000000000000000000000000
        ellipse|0000000000000000000111110000000000000000000000000000000000000000000000000000000000000000000000000000
        """

    static func rows(_ text: String) -> [[String]] {
        text.split(separator: "\n").map { line in
            line.trimmingCharacters(in: .whitespaces).split(separator: "|", omittingEmptySubsequences: false)
                .map(String.init)
        }
    }

    static let expectedNotWrong: [String: Expected] = Dictionary(uniqueKeysWithValues: rows(notWrong).map { cells in
        ("\(cells[0])|\(cells[1])", Expected(outcome: cells[2], headline: cells[3], detail: cells[4]))
    })

    static func expected(figure: String, phrase: String) -> Expected {
        expectedNotWrong["\(figure)|\(phrase)"] ?? Expected(outcome: "wrong")
    }

    static func phrase(_ modifier: String, _ base: String) -> String {
        modifier.isEmpty ? base : "\(modifier) \(base)"
    }

    /// The corners of each example polygon, by name.
    static let corners: [String: [CGPoint]] = Dictionary(uniqueKeysWithValues: rows(measured).map { cells in
        let points = cells[9].split(separator: ";").map { pair in
            let xy = pair.split(separator: ",").map { Double($0)! }
            return CGPoint(x: xy[0], y: xy[1])
        }
        return (cells[0], points)
    })

    /// The facts of an example shape: the two curves, or a polygon from its corners.
    static func facts(of name: String) -> ShapeFacts {
        switch name {
        case "drawn circle": return .circle
        case "ellipse": return .otherCurve
        default: return ShapeFacts(corners: corners[name]!)
        }
    }

    static func outcome(of verdict: ShapeNameVerdict) -> String {
        switch verdict {
        case .right: return "right"
        case .wrong: return "wrong"
        case let .moreGeneral(_, reason): return "general:\(reason)"
        case let .disputed(word): return "disputed:\(word)"
        }
    }
}

// MARK: - Names checked against the shape in the picture

struct FBGShapeNameTests {
    static func nameQuestion(_ figure: String) -> Year2ShapeQuestion {
        Year2ShapeQuestion(kind: .name, figureIndex: Year2ShapeQuestion.figures.firstIndex { $0.name == figure }!)
    }

    /// Checks one typed answer against what the oracle expects: marked right or wrong, or asked for again with the
    /// oracle's words, read out as shown.
    fileprivate static func check(_ question: Year2ShapeQuestion, typed: String, expected: FBGOracle.Expected,
                      sourceLocation: SourceLocation = #_sourceLocation) {
        let label = "\(question.figure.name): [\(typed)]"
        #expect(FBGOracle.outcome(of: question.nameVerdict(typed)) == expected.outcome, "\(label)",
                sourceLocation: sourceLocation)
        let outcome: Year2ShapeQuestion.Outcome = expected.outcome == "right" ? .correct : .incorrect
        #expect(question.evaluate(typed) == outcome, "\(label)",
                sourceLocation: sourceLocation)
        let message = question.askedAgain(typed)
        if expected.outcome == "right" || expected.outcome == "wrong" {
            #expect(message == nil, "\(label)", sourceLocation: sourceLocation)
        } else {
            #expect(message?.message.text == expected.headline, "\(label)", sourceLocation: sourceLocation)
            #expect(message?.message.spoken == expected.headline, "\(label)", sourceLocation: sourceLocation)
            #expect(message?.detail?.text == expected.detail, "\(label)", sourceLocation: sourceLocation)
            #expect(message?.detail?.spoken == expected.detail, "\(label)", sourceLocation: sourceLocation)
        }
    }

    /// The oracle uses the app's words and figures, in the same order.
    @Test func theOracleUsesTheAppsWords() {
        #expect(FBGOracle.modifiers.dropFirst().elementsEqual(ShapePhrase.Modifier.allCases.map(\.rawValue)))
        #expect(FBGOracle.bases == ShapePhrase.Base.allCases.map(\.rawValue))
        #expect(FBGOracle.figures == Year2ShapeQuestion.figures.map(\.name))
        for figure in Year2ShapeQuestion.figures {
            #expect(ShapePhrase.Base(rawValue: figure.name) != nil, "\(figure.name)")
        }
        #expect(FBGOracle.expectedNotWrong.count == 83)
        #expect(FBGOracle.corners.count == 31)
    }

    /// The oracle measured the shapes where the app draws them: `ShapeMaker` puts the corners there, for every
    /// figure, and the app measures the same facts from them as from the oracle's copy.
    @Test func theDrawnShapesAreTheOraclesShapes() {
        for (index, figure) in Year2ShapeQuestion.figures.enumerated() {
            let question = Year2ShapeQuestion(kind: .name, figureIndex: index)
            guard figure.straightSides > 0 else {
                #expect(question.drawnFacts == .circle)
                continue
            }
            let drawn = ShapeMaker.corners(sides: figure.straightSides, in: CGRect(x: 0, y: 0, width: 100, height: 100))
            let oracle = FBGOracle.corners["drawn \(figure.name)"]!
            #expect(drawn.count == oracle.count)
            for (a, b) in zip(drawn, oracle) {
                #expect(abs(a.x - b.x) < 1e-9 && abs(a.y - b.y) < 1e-9, "\(figure.name): \(a) \(b)")
            }
            #expect(question.drawnFacts == ShapeFacts(corners: oracle))
            // The pictures are all regular, as the VoiceOver label says.
            #expect(question.drawnFacts.sidesEqual && question.drawnFacts.anglesEqual)
        }
    }

    /// Every figure × every describing word × every shape word, 1,008 in all, is marked, or asked for again, as the
    /// oracle says.
    @Test func everyNameForEveryFigureIsAsTheOracleSays() {
        var tally: [String: Int] = [:]
        for figure in FBGOracle.figures {
            let question = Self.nameQuestion(figure)
            for modifier in FBGOracle.modifiers {
                for base in FBGOracle.bases {
                    let phrase = FBGOracle.phrase(modifier, base)
                    let expected = FBGOracle.expected(figure: figure, phrase: phrase)
                    Self.check(question, typed: phrase, expected: expected)
                    tally[String(expected.outcome.prefix { $0 != ":" }), default: 0] += 1
                    // A name that is asked for again says back what was typed, and never the shape's own name.
                    if case let .moreGeneral(said, _) = question.nameVerdict(phrase) {
                        #expect(said.display == phrase)
                    }
                    if let message = question.askedAgain(phrase) {
                        for text in [message.message.text, message.detail?.text ?? ""] {
                            #expect(!text.lowercased().contains(figure), "\(figure): \(text)")
                        }
                    }
                }
            }
        }
        #expect(tally == ["wrong": 925, "right": 23, "general": 45, "disputed": 15])
    }

    /// The ways a child might type the same name are read the same way: "a"/"an", capitals, a full stop or "!",
    /// spaces, "shape" after it, and other spellings of "right-angled" and "2D".
    @Test func otherWaysOfTypingTheSameNameAreReadTheSameWay() {
        var checked = 0
        for figure in FBGOracle.figures {
            let question = Self.nameQuestion(figure)
            for modifier in FBGOracle.modifiers {
                for base in FBGOracle.bases {
                    let phrase = FBGOracle.phrase(modifier, base)
                    let expected = FBGOracle.expected(figure: figure, phrase: phrase)
                    let article = "aeiou".contains(phrase.first!) ? "an" : "a"
                    var typed: [String] = ["\(article) \(phrase)", phrase.uppercased(),
                                           String(phrase.prefix(1)).uppercased() + String(phrase.dropFirst()),
                                 "\(phrase).", "\(phrase)!", "  \(phrase)  ", phrase.replacingOccurrences(of: " ", with: "  "),
                                 phrase.replacingOccurrences(of: " ", with: ""), "\(article.capitalized) \(phrase)."]
                    if modifier == "right-angled" {
                        let rest = String(phrase.dropFirst(modifier.count))
                        typed += ["right angled", "right-angle", "right angle", "right", "rightangled", "Right-Angled"]
                            .map { $0 + rest }
                    }
                    if base == "2D shape" {
                        typed += ["2-D", "2d", "2 D", "2-d"].map { phrase.replacingOccurrences(of: "2D", with: $0) }
                    }
                    for answer in typed {
                        Self.check(question, typed: answer, expected: expected)
                        checked += 1
                    }
                    // "a square shape" is a square; "a shape shape" isn't anything.
                    let shapeWords = ["shape", "2D shape", "flat shape"]
                    Self.check(question, typed: "\(phrase) shape",
                               expected: shapeWords.contains(base) ? FBGOracle.Expected(outcome: "wrong") : expected)
                    checked += 1
                }
            }
        }
        #expect(checked == 6 * 7 * 24 * 10 + 6 * 24 * 6 + 6 * 7 * 4)
    }

    /// Answers written out by hand, as a check on the oracle: right, true but less special, disputed, and wrong.
    @Test func examplesByHand() {
        let right: [String: [String]] = ["square": ["square", "Square.", "a square", "SQUARE", "regular quadrilateral", "right-angled rhombus",
                                "equilateral rectangle", "square shape"],
                     "triangle": ["triangle", "equilateral triangle", "an equilateral triangle", "regular triangle"],
                     "circle": ["circle", "a circle", "circle shape"],
                     "pentagon": ["pentagon", "regular pentagon"],
                     "hexagon": ["hexagon", "regular hexagon", "a regular hexagon", "equilateral hexagon"],
                     "octagon": ["octagon", "regular octagon", "an octagon"]]
        let general: [String: [String]] = ["square": ["rhombus", "a rhombus", "rectangle", "quadrilateral", "parallelogram", "polygon",
                                  "shape", "2D shape", "regular polygon", "equilateral quadrilateral"],
                       "triangle": ["polygon", "shape", "flat shape"],
                       "circle": ["ellipse", "an ellipse", "shape", "2D shape"],
                       "pentagon": ["polygon", "regular polygon"],
                       "hexagon": ["polygon", "a polygon", "regular polygon"],
                       "octagon": ["polygon", "shape"]]
        let disputed: [String: [String]] = ["square": ["kite", "a kite", "trapezium", "trapezoid", "isosceles trapezium"],
                        "triangle": ["isosceles triangle", "an isosceles triangle"]]
        let wrong: [String: [String]] = ["square": ["diamond", "a diamond", "diamond shape", "oblong", "cube", "sqaure", "squares", "the square",
                                "circle", "4", "rhombi", "irregular quadrilateral", "triangle"],
                     "triangle": ["scalene triangle", "right-angled triangle", "right triangle", "irregular triangle",
                                  "pyramid", "square", "3"],
                     "circle": ["oval", "round", "sphere", "regular circle", "polygon", "ring", "o"],
                     "pentagon": ["hexagon", "irregular pentagon", "5 sided shape", "kite"],
                     "hexagon": ["pentagon", "6 sided shape", "hex", "hexagons", "irregular hexagon", "trapezium",
                                 "rhombus"],
                     "octagon": ["hexagon", "8", "octogon", "kite", "stop sign"]]
        for (figure, answers) in right {
            for answer in answers {
                Self.check(Self.nameQuestion(figure), typed: answer, expected: .init(outcome: "right"))
            }
        }
        for (figure, answers) in general {
            for answer in answers {
                let verdict = Self.nameQuestion(figure).nameVerdict(answer)
                #expect(FBGOracle.outcome(of: verdict).hasPrefix("general:"), "\(figure): \(answer)")
                #expect(Self.nameQuestion(figure).evaluate(answer) == .incorrect)
                #expect(Self.nameQuestion(figure).askedAgain(answer)?.message.text.hasPrefix("Yes, it is a") == true)
            }
        }
        for (figure, answers) in disputed {
            for answer in answers {
                #expect(FBGOracle.outcome(of: Self.nameQuestion(figure).nameVerdict(answer)).hasPrefix("disputed:"),
                        "\(figure): \(answer)")
                #expect(Self.nameQuestion(figure).evaluate(answer) == .incorrect)
            }
        }
        for (figure, answers) in wrong {
            for answer in answers {
                Self.check(Self.nameQuestion(figure), typed: answer, expected: .init(outcome: "wrong"))
            }
        }

        // The reasons, which decide the second line.
        let square = Self.nameQuestion("square")
        #expect(square.nameVerdict("rhombus") == .moreGeneral(ShapePhrase(base: .rhombus), .rightAngles))
        #expect(square.nameVerdict("rectangle") == .moreGeneral(ShapePhrase(base: .rectangle), .equalSides))
        #expect(square.nameVerdict("quadrilateral") == .moreGeneral(ShapePhrase(base: .quadrilateral), .sidesAndCorners))
        #expect(Self.nameQuestion("circle").nameVerdict("ellipse") == .moreGeneral(ShapePhrase(base: .ellipse), .curve))
        #expect(square.nameVerdict("kite") == .disputed(word: "kite"))
        #expect(Self.nameQuestion("triangle").nameVerdict("isosceles triangle") == .disputed(word: "isosceles"))
        // A disputed word that isn't true by any way of defining it is wrong, not disputed.
        #expect(Self.nameQuestion("hexagon").nameVerdict("kite") == .wrong)
    }

    /// Diamond is still asked for again with the hint, and is the only answer that is; rhombus now has its own message.
    @Test func diamondStillHasItsOwnMessage() {
        let square = Self.nameQuestion("square")
        for answer in ["diamond", "a diamond", "Diamond.", "DIAMOND"] {
            #expect(square.asksAgainAboutTheTurnedSquare(answer))
            #expect(square.askedAgain(answer) == nil)
            #expect(square.evaluate(answer) == .incorrect)
        }
        for answer in ["rhombus", "a rhombus", "kite", "diamond shape", "diamonds"] {
            #expect(!square.asksAgainAboutTheTurnedSquare(answer))
        }
        #expect(square.askedAgain("rhombus")?.message.text == "Yes, it is a rhombus!")
    }

    /// Counting sides and corners is marked as before: a name is never asked for again there, and neither is a
    /// blank answer anywhere.
    @Test func onlyNamesAreAskedForAgain() {
        for index in Year2ShapeQuestion.figures.indices {
            for kind in [Year2ShapeQuestion.Kind.sides, .corners] {
                let question = Year2ShapeQuestion(kind: kind, figureIndex: index)
                for answer in ["polygon", "rhombus", "kite", "shape", "regular hexagon", "4", "", "  "] {
                    #expect(question.askedAgain(answer) == nil)
                }
                let count = kind == .sides ? question.figure.straightSides : question.figure.corners
                #expect(question.evaluate("\(count)") == .correct)
            }
            let name = Year2ShapeQuestion(kind: .name, figureIndex: index)
            for blank in ["", " ", "\n"] {
                #expect(name.askedAgain(blank) == nil)
                #expect(name.evaluate(blank) == .unanswered)
            }
        }
    }

    /// 1,000 questions as the game makes them: the generator is unchanged, and the shape's own name is always right
    /// and never asked for again.
    @Test func theShapesOwnNameIsAlwaysRight() {
        var generator = SeededGenerator(seed: 2026_11_17)
        var seen = Set<String>()
        for _ in 0..<1000 {
            let question = Year2ShapeQuestion.random(using: &generator)
            seen.insert("\(question.kind) \(question.figure.name)")
            switch question.kind {
            case .name:
                let name = question.figure.name
                for answer in [name, "a \(name)", name.uppercased() + ".", "\(name) shape"] {
                    #expect(question.evaluate(answer) == .correct, "\(answer)")
                    #expect(question.nameVerdict(answer) == .right, "\(answer)")
                    #expect(question.askedAgain(answer) == nil, "\(answer)")
                    #expect(!question.asksAgainAboutTheTurnedSquare(answer))
                }
            case .sides, .corners:
                let count = question.kind == .sides ? question.figure.straightSides : question.figure.corners
                #expect(question.evaluate("\(count)") == .correct)
                #expect(question.askedAgain(question.figure.name) == nil)
            }
        }
        #expect(seen.count == 18)
    }
}

// MARK: - Measuring the shapes

struct FBGShapeFactsTests {
    /// The corners turned, made bigger and moved, so that rounding differs from the oracle's.
    static func moved(_ points: [CGPoint]) -> [CGPoint] {
        let angle = 0.37, scale = 13.7
        return points.map { p in
            CGPoint(x: -250.5 + scale * (p.x * cos(angle) - p.y * sin(angle)),
                    y: 41.25 + scale * (p.x * sin(angle) + p.y * cos(angle)))
        }
    }

    /// Every example polygon measures as the oracle measured it, starting at any corner, going either way round,
    /// and turned, bigger and moved.
    @Test func everyExampleMeasuresAsTheOracleSays() {
        var checked = 0
        for cells in FBGOracle.rows(FBGOracle.measured) {
            let name = cells[0], corners = FBGOracle.corners[name]!
            let n = corners.count
            #expect(Int(cells[1]) == n)
            let variants: [[CGPoint]] = [corners, corners.reversed(), Self.moved(corners), Self.moved(corners.reversed())]
            for points in variants {
                for start in 0..<n {
                    let order = Array(points[start...] + points[..<start])
                    let facts = ShapeFacts(corners: order)
                    let label = "\(name) from corner \(start)"
                    #expect(facts.isPolygon && !facts.isCurve && !facts.isCircle, "\(label)")
                    #expect(facts.sides == n, "\(label)")
                    #expect("\(facts.sidesEqual)" == cells[2], "\(label)")
                    #expect("\(facts.anglesEqual)" == cells[3], "\(label)")
                    #expect("\(facts.rightAngles)" == cells[4], "\(label)")
                    #expect("\(facts.parallelPairs)" == cells[5], "\(label)")
                    #expect("\(facts.hasTwoPairsOfEqualNeighbours)" == cells[6], "\(label)")
                    #expect("\(facts.hasTwoEqualSides)" == cells[7], "\(label)")
                    #expect("\(facts.hasMirrorLineThroughParallelSides)" == cells[8], "\(label)")
                    checked += 1
                }
            }
        }
        #expect(checked == 4 * FBGOracle.rows(FBGOracle.measured).reduce(0) { $0 + Int($1[1])! })
    }

    /// Every phrase is true, false or true by some ways only, of every example shape, as the oracle says.
    @Test func everyPhraseOnEveryExampleIsAsTheOracleSays() {
        let rows = FBGOracle.rows(FBGOracle.truth)
        let phrases = rows[0]
        #expect(phrases.count == 100)
        #expect(rows.count == 34)
        for cells in rows.dropFirst() {
            let facts = FBGOracle.facts(of: cells[0])
            let codes = Array(cells[1])
            #expect(codes.count == phrases.count)
            for (phrase, code) in zip(phrases, codes) {
                guard let parsed = ShapePhrase(typedName: Year2ShapeQuestion.typedName(phrase)) else {
                    Issue.record("\(phrase) isn't read")
                    continue
                }
                #expect(parsed.display == phrase)
                let readings = ShapeNames.readings(of: parsed, on: facts)
                let measured: Character = readings.allSatisfy { $0 } ? "1" : readings.contains(true) ? "2" : "0"
                #expect(measured == code, "\(cells[0]): \(phrase)")
                // Only a disputed word has more than one reading.
                #expect((readings.count > 1) == (parsed.disputedWord != nil), "\(phrase)")
            }
        }
    }

    static func holds(_ fact: ShapeNames.Fact, of f: ShapeFacts) -> Bool {
        switch fact {
        case .polygon: return f.isPolygon
        case let .sides(n): return f.isPolygon && f.sides == n
        case .curve: return f.isCurve
        case .circle: return f.isCircle
        case .sidesEqual: return f.isPolygon && f.sidesEqual
        case .anglesEqual: return f.isPolygon && f.anglesEqual
        case .allRightAngles: return f.isPolygon && f.rightAngles == f.sides
        case .someRightAngle: return f.rightAngles >= 1
        case .twoParallelPairs: return f.parallelPairs == 2
        }
    }

    /// What the app works out from a name's words is true of every example shape the name is true of, by any way
    /// of defining its words: the rules it follows (a 4-sided shape with equal angles has 4 right angles, and so on)
    /// don't promise anything that isn't so.
    @Test func whatTheWordsPromiseIsTrue() {
        let rows = FBGOracle.rows(FBGOracle.truth)
        var checked = 0
        for cells in rows.dropFirst() {
            let facts = FBGOracle.facts(of: cells[0])
            for phrase in rows[0] {
                let parsed = ShapePhrase(typedName: Year2ShapeQuestion.typedName(phrase))!
                guard ShapeNames.readings(of: parsed, on: facts).contains(true) else { continue }
                for fact in ShapeNames.closure(of: ShapeNames.guaranteed(by: parsed)) {
                    #expect(Self.holds(fact, of: facts), "\(cells[0]): \(phrase) promises \(fact)")
                    checked += 1
                }
            }
        }
        #expect(checked > 300)
    }
}

// MARK: - Wording and the screen

struct FBGWordingTests {
    static let messages: [AskedAgainMessage] = FBGOracle.figures.flatMap { figure in
        FBGOracle.modifiers.flatMap { modifier in
            FBGOracle.bases.compactMap { base in
                FBGShapeNameTests.nameQuestion(figure).askedAgain(FBGOracle.phrase(modifier, base))
            }
        }
    }

    /// Short, for Year 2, and never "Correct" or "Incorrect". "Yes" only for a name that is true by every way of
    /// defining it; a disputed word gets neither yes nor no. The second line always asks again.
    @Test func theWording() {
        #expect(Self.messages.count == 60)
        for message in Self.messages {
            let headline = message.message.text, detail = message.detail?.text ?? ""
            #expect(headline.split(separator: " ").count <= 8, "\(headline)")
            #expect(detail.split(separator: " ").count <= 18, "\(detail)")
            #expect(detail.hasSuffix("?"), "\(detail)")
            for text in [headline, detail] {
                #expect(!text.contains("Correct") && !text.contains("Incorrect") && !text.lowercased().contains("wrong"))
            }
            if headline.hasPrefix("People use the word") {
                #expect(!headline.contains("Yes") && !headline.contains("No") && !detail.contains("Yes"))
                #expect(detail == "Look at its sides and corners. What is its special name?")
            } else {
                #expect(headline.hasPrefix("Yes, it is a") && headline.hasSuffix("!"), "\(headline)")
                #expect(detail.hasPrefix("It has a more special name too"), "\(detail)")
            }
        }
        #expect(Set(Self.messages.compactMap(\.detail?.text)).count == 5)
    }

    /// VoiceOver reads the message and its second line as one announcement.
    @Test func voiceOverReadsBothLines() {
        let message = FBGShapeNameTests.nameQuestion("square").askedAgain("rhombus")!
        let feedback = AnswerFeedbackText(message: message.message.text, spokenMessage: message.message.spoken,
                                          detail: message.detail)
        #expect(feedback.announcement == "Yes, it is a rhombus! It has a more special name too, because all 4 corners "
                + "are right angles. What is it?")
    }

    /// The screen asks again before marking, without scoring, a sound, a count towards Skip or a hint; works the
    /// message out first so that no other message keeps an earlier second line; keeps it until the answer is changed
    /// (FB-G corrections, `FBGCorrectionsTests`); and clears it with a new question. No other screen uses it.
    @Test func theScreenAsksAgainWithoutScoring() throws {
        let view = try FBGSource.view("Year2ShapesView")
        let check = try FBGSource.function("private func checkAnswer()", in: view)

        let advancing = try FBGSource.position(of: "guard !progress.isAdvancing else { return }", in: check)
        let workedOut = try FBGSource.position(of: "askedAgain = current.askedAgain(answerString)", in: check)
        let diamond = try FBGSource.position(of: "guard !current.asksAgainAboutTheTurnedSquare(answerString) else {",
                                             in: check)
        let asks = try FBGSource.position(of: "if let askedAgain {", in: check)
        let marked = try FBGSource.position(of: "switch current.evaluate(answerString)", in: check)
        #expect(advancing < workedOut && workedOut < diamond && diamond < asks && asks < marked)

        let block = FBGSource.slice(check, from: asks, to: marked)
        #expect(block.contains("responseMessage = askedAgain.message.text"))
        #expect(block.contains("showFeedback()") && block.contains("return"))
        for forbidden in ["points", "playSound", "recordWrongAttempt", "recordSubmission", "totalQuestionsAnswered",
                          "hint =", "saveData"] {
            #expect(!block.contains(forbidden), "\(forbidden)")
        }
        // Set in two places only: worked out for every answer, and cleared by a new question.
        #expect(FBGSource.count("askedAgain = ", in: view) == 2)
        let reset = try FBGSource.function("private func resetQuestion()", in: view)
        #expect(reset.contains("askedAgain = nil"))

        #expect(view.contains("AnswerFeedbackText(message: responseMessage, spokenMessage: askedAgain?.message.spoken,"))
        #expect(view.contains("detail: askedAgain?.detail, alsoSaying: hintAnnouncement,"))
        let show = try FBGSource.function("private func showFeedback()", in: view)
        #expect(show.contains("guard let seconds = Self.secondsShown(responseMessage, askingAgain: askedAgain != nil) else { return }"))
        #expect(show.contains("guard messageClock.isShowing(shown) else { return }"))

        // Only the Shapes question and screen use these. (Algebra has its own askedAgain, from Stage 9C Batch 2.)
        let content = try String(contentsOf: FBGSource.projectFolder.appendingPathComponent("Maths Quest/ContentView.swift"),
                                 encoding: .utf8)
        #expect(FBGSource.count("ShapeNames.", in: content) == 2)
        #expect(FBGSource.count(".askedAgain(answerString)", in: content) == 1)
        #expect(FBGSource.count("current.askedAgain(answerString)", in: content) == 1)
    }
}

// MARK: - FB-G corrections

/// Every background a child can choose, as `Stage6CContrastTests` measures them: each shop colour at each strength, and
/// the starting colour as old saves wrote it.
private let fbgEveryBackground: [ChosenBackground] =
    colours.flatMap { colour in colour.opacities.map { ChosenBackground(hex: colour.hexCode, opacity: $0.opacity) } }
    + [ChosenBackground(hex: "0000FF", opacity: 0.8)]

/// The owner-approved corrections to FB-G, 18 Nov 2026:
/// - The question asks for the shape's special name, for all six shapes.
/// - A Debug build launched for UI testing can name the first Shapes question, so that a UI test needn't search for
///   it. Every question after it, and every question in a Release build, is random as before.
/// - A message asking again, for a true name or for "diamond", stays until the child changes the answer or the
///   question changes, rather than going after a set time, and isn't red, as it isn't marking the answer wrong.
struct FBGCorrectionsTests {
    static let kinds: [(word: String, kind: Year2ShapeQuestion.Kind)] = [("sides", .sides), ("corners", .corners), ("name", .name)]

    static func arguments(_ value: String...) -> [String] {
        ["-AppleLanguages", "(en)", UITestFirestore.launchArgument, UITestShapesQuestion.argument] + value
    }

    /// The same words for every shape, asking for its special name: the name that says most about it.
    @Test func theQuestionAsksForTheSpecialName() {
        let words = Year2ShapeQuestion.figures.indices.map { Year2ShapeQuestion(kind: .name, figureIndex: $0).text }
        #expect(words.count == 6)
        #expect(Set(words) == ["What is the special name for this shape?"])
        // The other two questions are unchanged.
        #expect(Year2ShapeQuestion(kind: .sides, figureIndex: 0).text == "How many straight sides does this shape have?")
        #expect(Year2ShapeQuestion(kind: .corners, figureIndex: 0).text == "How many corners does this shape have?")
    }

    /// Each of the 18 questions can be named, as kind:shape.
    @Test func everyQuestionCanBeNamed() {
        var named = 0
        for (word, kind) in Self.kinds {
            for (index, figure) in Year2ShapeQuestion.figures.enumerated() {
                let question = UITestShapesQuestion.question(forLaunchArguments: Self.arguments("\(word):\(figure.name)"))
                #expect(question == Year2ShapeQuestion(kind: kind, figureIndex: index), "\(word):\(figure.name)")
                named += 1
            }
        }
        #expect(named == 18)
    }

    /// Only with the UI-testing setting, and only for a value that names a question exactly. Otherwise the first
    /// question is random.
    @Test func nothingElseNamesAQuestion() {
        // Without the UI-testing setting.
        #expect(UITestShapesQuestion.question(forLaunchArguments: [UITestShapesQuestion.argument, "name:square"]) == nil)
        #expect(UITestShapesQuestion.question(forLaunchArguments: ["-AppleLanguages", "(en)"]) == nil)
        #expect(UITestShapesQuestion.question(forLaunchArguments: [UITestFirestore.launchArgument]) == nil)
        // With it, but no value, or a value that names nothing.
        #expect(UITestShapesQuestion.question(forLaunchArguments: [UITestFirestore.launchArgument, UITestShapesQuestion.argument]) == nil)
        for value in ["", "name", "square", "name:", ":square", "name:square:", "name:square:extra", "Name:square",
                      "name:Square", "name: square", "colour:square", "name:rhombus", "name:rectangle", "sides:4"] {
            #expect(UITestShapesQuestion.question(forLaunchArguments: Self.arguments(value)) == nil, "[\(value)]")
        }
    }

    /// The unit tests run without the UI-testing setting, as the app does for a child, so the first question is
    /// random: all 18 questions come up, in 2,000 tries, from the system's own random numbers.
    @Test func theFirstQuestionIsRandomWithoutTheSetting() {
        #expect(!ProcessInfo.processInfo.arguments.contains(UITestFirestore.launchArgument))
        #expect(!ProcessInfo.processInfo.arguments.contains(UITestShapesQuestion.argument))
        var seen: [String: Int] = [:]
        for _ in 0..<2_000 {
            let question = Year2ShapeQuestion.first()
            seen["\(question.kind)-\(question.figureIndex)", default: 0] += 1
        }
        #expect(seen.count == 18, "\(seen.keys.sorted())")
    }

    /// Questions come evenly from all 18, as before: with seeded random numbers, so the test gives the same result
    /// each time, each comes up within 15% of its share of 18,000.
    @Test func questionsComeEvenly() {
        var generator = SeededGenerator(seed: 2026_11_18)
        var counts: [String: Int] = [:]
        for _ in 0..<18_000 {
            let question = Year2ShapeQuestion.random(using: &generator)
            counts["\(question.kind)-\(question.figureIndex)", default: 0] += 1
        }
        #expect(counts.count == 18)
        for (question, count) in counts {
            #expect((850...1_150).contains(count), "\(question): \(count)")
        }
    }

    /// The screen's first question comes from `first()` and every later one from `random()`. The setting is read
    /// only inside `#if DEBUG`, in `first()`, and is defined only inside `#if DEBUG`, so Release builds have neither.
    @Test func onlyTheFirstQuestionCanBeNamedAndOnlyInDebug() throws {
        let view = try FBGSource.view("Year2ShapesView")
        #expect(view.contains("@State private var current = Year2ShapeQuestion.first()"))
        #expect(FBGSource.count("Year2ShapeQuestion.first()", in: view) == 1)
        let reset = try FBGSource.function("private func resetQuestion()", in: view)
        #expect(reset.contains("current = Year2ShapeQuestion.random()"))
        // The declaration and the reset: nothing else sets the question.
        #expect(FBGSource.count("current = ", in: view) == 2)

        let content = try String(contentsOf: FBGSource.projectFolder.appendingPathComponent("Maths Quest/ContentView.swift"),
                                 encoding: .utf8)
        let first = try FBGSource.function("static func first() -> Year2ShapeQuestion {", in: content)
        let lines = first.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let debug = try #require(lines.firstIndex(of: "#if DEBUG"))
        let end = try #require(lines.firstIndex(of: "#endif"))
        let reads = try #require(lines.firstIndex { $0.contains("UITestShapesQuestion.question(forLaunchArguments:") })
        #expect(debug < reads && reads < end)
        #expect(lines.last { !$0.isEmpty && $0 != "}" } == "return random()")
        // Used nowhere else in the app.
        let app = try FBGSource.appCode(excluding: "ShapeNames.swift")
        #expect(FBGSource.count("UITestShapesQuestion", in: first) == 1)
        #expect(FBGSource.count("UITestShapesQuestion", in: app) == 1)
        #expect(FBGSource.count("MathsQuestShapesQuestion", in: app) == 0)

        let names = try String(contentsOf: FBGSource.projectFolder.appendingPathComponent("Maths Quest/ShapeNames.swift"),
                               encoding: .utf8)
        let defined = try FBGSource.position(of: "enum UITestShapesQuestion {", in: names)
        let opened = names.range(of: "#if DEBUG", options: .backwards,
                                 range: names.startIndex..<names.index(names.startIndex, offsetBy: defined))
        let opening = try #require(opened)
        let between = names[opening.upperBound..<names.index(names.startIndex, offsetBy: defined)]
        #expect(!between.contains("#endif"))
        #expect(names[names.index(names.startIndex, offsetBy: defined)...].contains("#endif"))
    }

    static let askedAgain = FBGWordingTests.messages.map(\.message.text)
    static let marked = ["Please enter an answer!", "Incorrect. Try Again!", "Correct!"]

    /// A message asking again, for a true name or for "diamond", has no timer and isn't red. The others go after a
    /// second, green or red, as before.
    @Test func messagesAskingAgainStayAndAreNotRed() {
        #expect(Self.askedAgain.count == 60)
        for message in Self.askedAgain {
            #expect(Year2ShapesView.secondsShown(message, askingAgain: true) == nil, "\(message)")
            #expect(Year2ShapesView.tone(of: message, askingAgain: true) == .neutral, "\(message)")
        }
        #expect(Year2ShapesView.secondsShown(AnswerFormat.turnedSquare, askingAgain: false) == nil)
        #expect(Year2ShapesView.tone(of: AnswerFormat.turnedSquare, askingAgain: false) == .neutral)
        for message in Self.marked {
            #expect(Year2ShapesView.secondsShown(message, askingAgain: false) == 1, "\(message)")
            #expect(Year2ShapesView.tone(of: message, askingAgain: false) == .marked, "\(message)")
        }
    }

    /// The screen uses those for every message; the message without a timer goes when the answer is changed, as every
    /// message does (`hidesAnswerMessage`), or with its question; and the same message shown again, as when Return is
    /// pressed again on the same answer, is read out again.
    @Test func theScreenKeepsTheMessageUntilTheAnswerOrQuestionChanges() throws {
        let view = try FBGSource.view("Year2ShapesView")
        #expect(view.contains("tone: Self.tone(of: responseMessage, askingAgain: askedAgain != nil),"))
        #expect(view.contains("timesShown: messageClock.current)"))
        #expect(view.contains(".hidesAnswerMessage(whenChanged: [answerString], showMessage: $showMessage"))

        let show = try FBGSource.function("private func showFeedback()", in: view)
        let lines = show.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let shown = try #require(lines.firstIndex(of: "showMessage = true"))
        let numbered = try #require(lines.firstIndex(of: "let shown = messageClock.show()"))
        let noTimer = try #require(lines.firstIndex(of: "guard let seconds = Self.secondsShown(responseMessage, askingAgain: askedAgain != nil) else { return }"))
        let timer = try #require(lines.firstIndex(of: "DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {"))
        #expect(shown < numbered && numbered < noTimer && noTimer < timer)

        let reset = try FBGSource.function("private func resetQuestion()", in: view)
        let resetLines = reset.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let hides = try #require(resetLines.firstIndex(of: "showMessage = false"))
        let next = try #require(resetLines.firstIndex(of: "current = Year2ShapeQuestion.random()"))
        #expect(hides < next)
        // The message is shown in one place, as FBCViewWiringTests expects.
        #expect(FBGSource.count("if showMessage {", in: view) == 1)

        // Each message shown counts, so the same words shown again are announced again.
        let feedback = try FBGSource.view("AnswerFeedbackText")
        #expect(feedback.contains(".onChange(of: Reading(announcement: announcement, timesShown: timesShown)) { _, reading in"))
        #expect(feedback.contains("announce(reading.announcement)"))
        #expect(!feedback.contains(".onChange(of: announcement)"))
    }

    /// The neutral message is drawn in the colour the screen's own words use, which reads at 4.5:1 on every background
    /// the shop sells, at every strength, in light and dark mode. It has no red and no outline, and is read out as
    /// before.
    @Test func theNeutralMessageCanBeReadOnEveryBackground() throws {
        #expect(fbgEveryBackground.count == 61)
        for chosen in fbgEveryBackground {
            for scheme in [ColorScheme.light, .dark] {
                let behind = chosen.rgb(in: scheme)
                let words = try #require(ReadableOnBackground.onBackground.rgb(on: chosen, colorScheme: scheme))
                #expect(Contrast.ratio(words, behind) >= 4.5, "\(chosen.hex) \(chosen.opacity) \(scheme)")
            }
        }

        let feedback = try FBGSource.view("AnswerFeedbackText")
        let neutral = try FBGSource.function("case .neutral:", in: try FBGSource.function("private var headline: some View {", in: feedback))
        #expect(neutral.contains(".foregroundStyle(.onBackground)"))
        #expect(neutral.contains(".accessibilityLabel(spokenMessage ?? message)"))
        for forbidden in [".red", ".green", ".black", "offset("] {
            #expect(!neutral.contains(forbidden), "\(forbidden)")
        }
        // Marked messages are drawn as before.
        let marked = try FBGSource.function("private var markedHeadline: some View {", in: feedback)
        #expect(marked.contains(".foregroundColor(isCorrect ? .green : .red)"))
        #expect(AnswerFeedbackText(message: "x").tone == .marked)
    }

    /// VoiceOver reads a neutral message the same way as a marked one: the headline and its second line, once.
    @Test func voiceOverReadsTheNeutralMessage() {
        let message = FBGShapeNameTests.nameQuestion("hexagon").askedAgain("polygon")!
        let feedback = AnswerFeedbackText(message: message.message.text, spokenMessage: message.message.spoken,
                                          detail: message.detail, tone: .neutral, timesShown: 3)
        #expect(feedback.announcement == [message.message.spoken, message.detail!.spoken].joined(separator: " "))
        let diamond = AnswerFeedbackText(message: AnswerFormat.turnedSquare,
                                         alsoSaying: "Hint: \(AnswerFormat.turnedSquareExplanation.spoken)", tone: .neutral)
        #expect(diamond.announcement == "\(AnswerFormat.turnedSquare) Hint: \(AnswerFormat.turnedSquareExplanation.spoken)")
    }
}

private enum FBGSourceError: Error {
    case missing(String)
}

private enum FBGSource {
    static let projectFolder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    static func view(_ name: String) throws -> String {
        let source = try String(contentsOf: projectFolder.appendingPathComponent("Maths Quest/ContentView.swift"),
                                encoding: .utf8)
        guard let start = source.range(of: "\nstruct \(name): View {"),
              let end = source.range(of: "\n}\n", range: start.upperBound..<source.endIndex) else {
            throw FBGSourceError.missing(name)
        }
        return String(source[start.lowerBound..<end.upperBound])
    }

    static func function(_ opening: String, in body: String) throws -> String {
        guard let start = body.range(of: "    " + opening),
              let end = body.range(of: "\n    }\n", range: start.upperBound..<body.endIndex) else {
            throw FBGSourceError.missing(opening)
        }
        return String(body[start.lowerBound..<end.upperBound])
    }

    static func position(of needle: String, in text: String) throws -> Int {
        guard let range = text.range(of: needle) else {
            throw FBGSourceError.missing(needle)
        }
        return text.distance(from: text.startIndex, to: range.lowerBound)
    }

    static func slice(_ text: String, from start: Int, to end: Int) -> Substring {
        text[text.index(text.startIndex, offsetBy: start)..<text.index(text.startIndex, offsetBy: end)]
    }

    static func count(_ needle: String, in text: String) -> Int {
        text.components(separatedBy: needle).count - 1
    }

    /// Every Swift file in the app but `excluded`, without comment lines.
    static func appCode(excluding excluded: String) throws -> String {
        let folder = projectFolder.appendingPathComponent("Maths Quest")
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") && $0 != excluded }.sorted()
        #expect(files.count > 5)
        return try files.map { try String(contentsOf: folder.appendingPathComponent($0), encoding: .utf8) }
            .joined(separator: "\n")
            .components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }
}
