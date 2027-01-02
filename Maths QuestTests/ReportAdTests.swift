//
//  ReportAdTests.swift
//  Maths QuestTests
//
//  Report an ad: what a report says, and that it says nothing about the player.
//

import Foundation
import Testing
@testable import Maths_Quest

struct ReportAdTests {
    @Test func aReportIsTheChoiceAndTheAdsCode() {
        #expect(AdProblem.scary.report(adID: "CJabc123") == "[Ad report] It was scary or upsetting. Ad: CJabc123")
        #expect(AdProblem.wouldNotClose.report(adID: nil) == "[Ad report] It wouldn't close. Ad: not known")
    }

    @Test func everyChoiceIsDifferent() {
        #expect(AdProblem.allCases.count == 6)
        #expect(Set(AdProblem.allCases.map(\.rawValue)).count == 6)
    }

    @Test func theMessagesSayWhatHappened() {
        #expect(ReportAdView.SendStatus.failed.tone == .problem)
        #expect(ReportAdView.SendStatus.sent.tone == .success)
        #expect(ReportAdView.SendStatus.nothingChosen.message == "Please choose what was wrong first.")
    }
}
