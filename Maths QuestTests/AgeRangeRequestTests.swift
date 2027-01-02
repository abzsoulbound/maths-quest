//
//  AgeRangeRequestTests.swift
//  Maths QuestTests
//
//  The App Store's age range is asked for only where the law needs it, once, and the answer isn't kept.
//

import Foundation
import Testing
@testable import Maths_Quest

@MainActor
struct AgeRangeRequestTests {
    private struct NotAvailable: Error {}

    private func withDefaults(_ check: (UserDefaults) async throws -> Void) async throws {
        let name = "AgeRangeRequestTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try await check(defaults)
    }

    @Test func nobodyIsAskedWhereItIsNotRequired() async throws {
        try await withDefaults { defaults in
            var asked = 0
            await AgeRangeRequest.askIfRequired(defaults: defaults) { false } ask: { asked += 1 }
            #expect(asked == 0)
            // The law could start to apply later, so the next launch looks again.
            #expect(defaults.object(forKey: AgeRangeRequest.answeredKey) == nil)
        }
    }

    @Test func itIsAskedOnceWhereItIsRequired() async throws {
        try await withDefaults { defaults in
            var asked = 0
            for _ in 0..<3 {
                await AgeRangeRequest.askIfRequired(defaults: defaults) { true } ask: { asked += 1 }
            }
            #expect(asked == 1)
            #expect(defaults.object(forKey: AgeRangeRequest.answeredKey) as? Bool == true)
        }
    }

    @Test func aFailureIsTriedAgainNextTime() async throws {
        try await withDefaults { defaults in
            var asked = 0
            await AgeRangeRequest.askIfRequired(defaults: defaults) { throw NotAvailable() } ask: { asked += 1 }
            #expect(asked == 0)
            await AgeRangeRequest.askIfRequired(defaults: defaults) { true } ask: { asked += 1; throw NotAvailable() }
            #expect(asked == 1)
            #expect(defaults.object(forKey: AgeRangeRequest.answeredKey) == nil)
            await AgeRangeRequest.askIfRequired(defaults: defaults) { true } ask: { asked += 1 }
            #expect(asked == 2)
        }
    }
}
