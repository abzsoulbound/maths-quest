//
//  FeedbackBatchFBGUITests.swift
//  Maths QuestUITests
//

import XCTest

/// User feedback, batch FB-G, as a player sees it. In Year 2 Shapes, which asks "What is the special name for this
/// shape?", a name that is true of the shape in the picture but less special than its own name, or that uses a word
/// people define in different ways, is asked for again rather than marked. A more special name that is still true,
/// such as "regular hexagon", is right, and a false one is wrong.
///
/// The square, drawn standing on a corner, is named three ways before its own name:
/// - "rhombus", with Enter: "Yes, it is a rhombus!", and under it "It has a more special name too, because all 4
///   corners are right angles. What is it?"
/// - "Kite", with the keyboard's Return key: "People use the word kite in different ways.", and under it "Look at its
///   sides and corners. What is its special name?"
/// - "a rectangle", with Enter: "Yes, it is a rectangle!", and under it "It has a more special name too, because all
///   4 sides are the same length. What is it?"
///
/// Each one scores nothing, brings neither Skip nor a hint, and leaves the answer in its box and the question as it was.
/// Since the FB-G corrections the message has no timer: it is still there, readable and covering nothing, six seconds
/// after Enter; it stays while the answer box is tapped and the keyboard comes up; and it goes with the first key that
/// changes the answer. Then "triangle" is wrong, and Skip still doesn't show: Skip comes after two wrong answers, so
/// none of the three counted as one. "a square" is right and scores once, and only once.
///
/// The hexagon: "polygon", with Return, is asked for again the same way ("Yes, it is a polygon!", and under it "It has a
/// more special name too. Look at its sides and corners. What is it?"); "irregular hexagon" is wrong, because the
/// hexagon is drawn regular; "regular hexagon" is right and scores once.
///
/// Enter and Return both put the keyboard away, so both lines can then be read in full, at the default and the largest
/// text size. Only snapshots taken while nothing was moving are judged, as in FeedbackBatchFBBUITests.swift. The labels
/// checked are what VoiceOver reads when each line is touched; what it reads out as the message appears is an
/// announcement XCUITest can't hear, so `FBGWordingTests` and `FBGCorrectionsTests` check it. Each test opens Shapes on
/// its shape with the Debug-only setting `shapesQuestionArgument` (FB-G corrections), and checks from what the screen
/// shows that it is that shape: the number of corners VoiceOver reads round its edge.
@MainActor
final class FeedbackBatchFBGUITests: FeedbackBatchUITestCase {

    struct AskedAgain {
        let typed: String
        /// As shown and as VoiceOver reads it.
        let message: String
        /// The line under the message, as shown and as VoiceOver reads it.
        let detail: String
    }

    enum Key: String {
        case enter = "Enter"
        case returnKey = "Return"
    }

    static let rhombus = AskedAgain(
        typed: "rhombus", message: "Yes, it is a rhombus!",
        detail: "It has a more special name too, because all 4 corners are right angles. What is it?")
    static let kite = AskedAgain(
        typed: "Kite", message: "People use the word kite in different ways.",
        detail: "Look at its sides and corners. What is its special name?")
    static let rectangle = AskedAgain(
        typed: "a rectangle", message: "Yes, it is a rectangle!",
        detail: "It has a more special name too, because all 4 sides are the same length. What is it?")
    static let polygon = AskedAgain(
        typed: "polygon", message: "Yes, it is a polygon!",
        detail: "It has a more special name too. Look at its sides and corners. What is it?")

    /// The line under the message.
    var detailLine: XCUIElement { app.descendants(matching: .any)["AnswerFeedbackDetail"] }

    // MARK: - The square

    func testTheSquareIsAskedForItsSpecialName() throws {
        try checkTheSquare(largestText: false)
    }

    func testTheSquareIsAskedForItsSpecialNameAtTheLargestTextSize() throws {
        try checkTheSquare(largestText: true)
    }

    private func checkTheSquare(largestText: Bool) throws {
        if largestText {
            extraLaunchArguments = Self.largestText
        }
        let size = largestText ? ", largest text" : ""
        openShapes(on: "name:square")
        let start = currentPoints()
        XCTAssertFalse(hintCard.exists, "Shapes\(size): a hint showed before any answer.")

        checkAskedAgain(Self.rhombus, with: .enter, points: start, size)
        checkAskedAgain(Self.kite, with: .returnKey, points: start, size)
        checkAskedAgain(Self.rectangle, with: .enter, points: start, size)

        // Wrong, and still no Skip, which comes after two wrong answers: so none of the three counted as one.
        answer("triangle", expecting: .incorrect)
        assertPoints(start)
        XCTAssertFalse(skipButton.exists, "Shapes\(size): Skip showed after one wrong answer, so a name asked for "
                       + "again counted as wrong.")

        checkRightOnce("a square", points: start, size)
    }

    // MARK: - The hexagon

    func testTheHexagonIsAskedForItsSpecialName() throws {
        openShapes(on: "name:hexagon")
        let start = currentPoints()
        checkAskedAgain(Self.polygon, with: .returnKey, points: start, "")
        answer("irregular hexagon", expecting: .incorrect)
        assertPoints(start)
        XCTAssertFalse(skipButton.exists, "Shapes: Skip showed after one wrong answer, so \"polygon\" counted as wrong.")
        checkRightOnce("regular hexagon", points: start, "")
    }

    // MARK: - Helpers

    /// Types `name` and Enter: "Correct!", one point, and still one point once the next question shows.
    private func checkRightOnce(_ name: String, points: Int, _ size: String,
                                file: StaticString = #filePath, line: UInt = #line) {
        replaceText(in: answerField, with: name, file: file, line: line)
        pressEnter(expecting: .correct, file: file, line: line)
        assertPoints(points + 1, file: file, line: line)
        waitForNextQuestion(file: file, line: line)
        assertPoints(points + 1, file: file, line: line)
        XCTAssertFalse(hintCard.exists, "Shapes\(size), \"\(name)\": a hint showed on the next question.",
                       file: file, line: line)
    }

    /// One snapshot of the screen while the message may show, and when it was taken, in seconds from Enter or Return.
    private struct Sample {
        let time: TimeInterval
        let parts: QuestionParts
    }

    /// Types `asked.typed` and enters it with `key`, then checks that the message and the line under it show and can be
    /// read in full; that no point, hint or Skip comes with them; that the answer stays in the box and the question
    /// stays; that both lines are still there, readable and covering nothing, long after a timer would have taken them
    /// (`longAfterATimer`); and that the message stays as the box is tapped, then goes with the first key, with still
    /// nothing else changed.
    private func checkAskedAgain(_ asked: AskedAgain, with key: Key, points: Int, _ size: String,
                                 file: StaticString = #filePath, line: UInt = #line) {
        let when = "Shapes\(size), \"\(asked.typed)\" with \(key.rawValue)"
        replaceText(in: answerField, with: asked.typed, file: file, line: line)
        XCTAssertTrue(waitQuickly(timeout: 5) { shownMessage() == nil && enterButton.isEnabled },
                      "\(when): Enter wasn't available.", file: file, line: line)
        let overhang = keyboardIsOnScreen ? keyboard.frame.minY - keyboardGlassFrame.minY : 0
        switch key {
        case .enter:
            tap(enterButton, file: file, line: line)
        case .returnKey:
            XCTAssertTrue(answerField.hasKeyboardFocus, "\(when): the answer box lost its focus after typing.",
                          file: file, line: line)
            answerField.typeText("\n")
        }

        // Reads the screen until both lines have stood still for a moment, or the message goes.
        let start = Date()
        var samples: [Sample] = []
        var still: [Sample] = []
        var runStart: Sample?
        var shownDetail: String?
        while Date().timeIntervalSince(start) < 4, still.isEmpty {
            let parts = questionParts()
            guard !parts.area.isNull else {
                continue // The snapshot failed.
            }
            let sample = Sample(time: Date().timeIntervalSince(start), parts: parts)
            samples.append(sample)
            guard parts.message != nil, detail(in: parts, asked) != nil else {
                if samples.contains(where: { $0.parts.message != nil }) && parts.message == nil {
                    break // The message has gone.
                }
                runStart = nil
                continue
            }
            shownDetail = shownDetail ?? (try? detailLine.snapshot())?.label
            if let first = runStart, sameFrames(first.parts, parts, asked) {
                if sample.time - first.time >= 0.15 {
                    still.append(sample)
                }
            } else {
                runStart = sample
            }
        }
        attachScreenshot("\(when): the message")
        attachText("\(when): snapshots", log(samples, asked, overhang: overhang))

        let shown = samples.compactMap(\.parts.message).first?.label
        print("FBG|asked again|\(when)|\(shown ?? "none")|\(shownDetail ?? "none")")
        XCTAssertEqual(shown, asked.message, "\(when): the message.", file: file, line: line)
        XCTAssertEqual(shownDetail, asked.detail, "\(when): the line under the message.", file: file, line: line)

        // Both lines in full, once the keyboard has gone; only the first line is kept above a keyboard that is up.
        if let sample = still.first {
            let area = visibleArea(of: sample.parts, overhang: overhang)
            var problems: [String] = []
            if let message = sample.parts.message {
                var frame = message.frame
                if sample.parts.keyboardUp {
                    let width = min(sample.parts.window.isNull ? sample.parts.area.width : sample.parts.window.width,
                                    600)
                    frame.size.height = min(frame.height,
                                            UIFont.systemFont(ofSize: width * 0.075, weight: .bold).lineHeight)
                }
                if !isInView(frame, area) {
                    problems.append("the message \(frame) is \(percentInView(frame, area))% in view")
                }
            }
            if let detail = detail(in: sample.parts, asked), !sample.parts.keyboardUp, !isInView(detail.frame, area) {
                problems.append("the line under it \(detail.frame) is \(percentInView(detail.frame, area))% in view")
            }
            XCTAssertFalse(sample.parts.keyboardUp, "\(when): the keyboard was still up.", file: file, line: line)
            XCTAssertTrue(problems.isEmpty, "\(when): can't be read in full in \(area) at "
                          + String(format: "%.2f s: ", sample.time) + problems.joined(separator: "; "),
                          file: file, line: line)
        } else {
            XCTFail("UNVERIFIED: \(when): the message and the line under it were never seen standing still, so whether "
                    + "they can be read couldn't be checked.", file: file, line: line)
        }

        func checkNothingElseChanged(_ moment: String, typed: String) {
            XCTAssertFalse(hintCard.exists, "\(when) \(moment): a hint showed.", file: file, line: line)
            XCTAssertFalse(skipButton.exists, "\(when) \(moment): Skip showed, so the answer counted as wrong.",
                           file: file, line: line)
            XCTAssertEqual(typedText(in: answerField), typed, "\(when) \(moment): the answer box changed.",
                           file: file, line: line)
            XCTAssertTrue(text(Self.shapesNameQuestion).exists, "\(when) \(moment): the question changed.",
                          file: file, line: line)
            assertPoints(points, file: file, line: line)
        }
        checkNothingElseChanged("with the message showing", typed: asked.typed)
        checkMessageStays(asked.message, detail: asked.detail, since: start, until: Self.longAfterATimer, when,
                          file: file, line: line)
        checkNothingElseChanged("with the message still showing", typed: asked.typed)
        let shortened = checkTheFirstKeyHidesTheMessage(asked.message, when, file: file, line: line)
        pause(0.5)
        checkNothingElseChanged("after the answer was changed", typed: shortened)
    }

    /// The line under the message in one snapshot, found by what it says.
    private func detail(in parts: QuestionParts, _ asked: AskedAgain) -> QuestionPart? {
        parts.words.first { $0.label == asked.detail }
    }

    /// Whether the keyboard, the message and the line under it are where they were.
    private func sameFrames(_ a: QuestionParts, _ b: QuestionParts, _ asked: AskedAgain) -> Bool {
        let first = [a.keyboard, a.message?.frame ?? .null, detail(in: a, asked)?.frame ?? .null]
        let second = [b.keyboard, b.message?.frame ?? .null, detail(in: b, asked)?.frame ?? .null]
        return zip(first, second).allSatisfy { x, y in
            if x.isNull || y.isNull {
                return x.isNull && y.isNull
            }
            return abs(x.minX - y.minX) <= 0.5 && abs(x.minY - y.minY) <= 0.5
                && abs(x.width - y.width) <= 0.5 && abs(x.height - y.height) <= 0.5
        }
    }

    private func log(_ samples: [Sample], _ asked: AskedAgain, overhang: CGFloat) -> String {
        let lines = samples.map { sample -> String in
            let parts = sample.parts
            return [
                String(format: "%.2f s", sample.time),
                parts.keyboardUp ? "keyboard \(parts.keyboard)" : "keyboard down",
                "message " + (parts.message.map { "\"\($0.label)\" \($0.frame)" } ?? "none"),
                "line under it " + (detail(in: parts, asked).map { "\($0.frame)" } ?? "none"),
                "Enter " + (parts.enter.map { "\($0)" } ?? "none"),
                "visible \(visibleArea(of: parts, overhang: overhang))",
            ].joined(separator: " | ")
        }
        return (["Keyboard glass \(overhang) pt above the keyboard XCUITest reports. Times are from Enter or Return."]
                + lines).joined(separator: "\n")
    }
}
