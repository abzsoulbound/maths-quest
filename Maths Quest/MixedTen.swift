//
//  MixedTen.swift
//  Maths Quest
//
//  FB-I: Mixed 10, ten questions in a row mixed from a year's three activities, for Years 1 and 2.
//

import SwiftUI

/// FB-I: one round of Mixed 10. Ten questions in a row from the year's three activities, each asked by that activity's
/// own screen, so the questions, marking, hints, sounds, points and Skip are the activity's own, Starting out included
/// in Year 1. Each activity asks three questions and one of them, picked at random, a fourth, in a random order.
///
/// A round counts how many questions were answered correctly, for the score at its end; a wrong answer first doesn't
/// stop a question counting, as it doesn't stop it scoring a point, and a skipped question doesn't count. A round has
/// no timer and is never saved: it lasts while its screen is open, and the saved game is the same with or without it.
struct MixedRound: Equatable {
    static let length = 10
    /// The years with Mixed 10.
    static let years = 1...2

    /// The activity that asks each question, in order.
    let activities: [Activity]
    /// The question on screen, from 1, or `length + 1` once the round is over.
    private(set) var number = 1
    /// How many of the questions so far were answered correctly.
    private(set) var score = 0

    /// A round asking its questions from `activities`, in order, one for each question.
    init(activities: [Activity]) {
        precondition(activities.count == Self.length, "A round of Mixed 10 has \(Self.length) questions")
        self.activities = activities
    }

    var isFinished: Bool { number > Self.length }

    /// The activity asking the question on screen, or nil once the round is over.
    var current: Activity? { isFinished ? nil : activities[number - 1] }

    static func random<G: RandomNumberGenerator>(year: Int, using generator: inout G) -> MixedRound {
        let three = Activity.activities(inYear: year)
        precondition(years.contains(year) && three.count == 3, "Mixed 10 is for Years 1 and 2")
        let fourth = three[Int.random(in: three.indices, using: &generator)]
        return MixedRound(activities: (three + three + three + [fourth]).shuffled(using: &generator))
    }

    static func random(year: Int) -> MixedRound {
        var generator = SystemRandomNumberGenerator()
        return random(year: year, using: &generator)
    }

    /// Question `question` is over, answered correctly or skipped, and the next one, or the end, comes on. Returns
    /// false and changes nothing unless it's the question on screen, so each question counts once.
    @discardableResult
    mutating func finish(question: Int, correct: Bool) -> Bool {
        guard question == number, !isFinished else { return false }
        if correct {
            score += 1
        }
        number += 1
        return true
    }

    /// What the end of a round says, and VoiceOver reads.
    static func result(score: Int) -> String {
        "You got \(score) out of \(length)!"
    }

    /// The line under Mixed 10 on the year menu. Year 1's says so while Starting out is on, as its activities' do.
    /// Like theirs, each is one line on the smallest iPhone at the usual text size.
    static func summary(startingOut: Bool) -> String {
        startingOut ? "10 questions, smaller numbers" : "10 questions from all three"
    }
}

/// FB-I: given to an activity's screen while it asks a question in Mixed 10. See `MixedRound`.
struct MixedQuestion {
    /// Which question it is, from 1 to `MixedRound.length`.
    let number: Int
    /// Ends the question, answered correctly or skipped, and brings on the round's next question or its end.
    let finish: @MainActor (_ answeredCorrectly: Bool) -> Void

    /// "Question 3 of 10", above the question.
    var title: String {
        "Question \(number) of \(MixedRound.length)"
    }
}

extension EnvironmentValues {
    /// Set while an activity's screen asks a question in Mixed 10, and nil everywhere else. The activities in Years 1
    /// and 2 read it when their question is over, in `resetQuestion()`, and `QuestionLayout` shows its title.
    @Entry var mixedQuestion: MixedQuestion? = nil
}

/// FB-I: the Mixed 10 screen for `year`. Each question is the activity's own screen, opened fresh, as it is from the
/// year menu, and told which question it is; after the tenth comes the score, with Play again. Going Home leaves the
/// round, which isn't kept.
///
/// This screen isn't marked as a question screen or a menu (`questionScreen()`, `adBreakPoint()`): each activity's
/// screen already keeps the interstitial away while its question shows, and the interstitial only appears on arriving
/// at a menu, so where an ad can appear is unchanged.
struct MixedTenView: View {
    let year: Int
    @State private var round: MixedRound

    init(year: Int) {
        self.year = year
        _round = State(initialValue: MixedRound.random(year: year))
    }

    var body: some View {
        if let activity = round.current {
            let number = round.number
            ActivityScreen(activity: activity)
                .environment(\.mixedQuestion, MixedQuestion(number: number) { answeredCorrectly in
                    round.finish(question: number, correct: answeredCorrectly)
                })
                // A new screen for each question, even from the same activity, so each starts as the activity always
                // does, with its own first question and nothing left over from the last.
                .id(number)
        } else {
            MixedTenResult(year: year, score: round.score) {
                round = MixedRound.random(year: year)
            }
        }
    }
}

/// FB-I: "Question 3 of 10", under the header while Mixed 10 asks a question. It's a heading, and VoiceOver moves to
/// it as each question appears, so the question is read from the start.
struct MixedQuestionHeading: View {
    let question: MixedQuestion
    @AccessibilityFocusState private var isFocused: Bool

    var body: some View {
        Text(question.title)
            .scaledFont(size: 18, maximum: 28)
            .fontWeight(.bold)
            .foregroundStyle(.onBackground)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal)
            .padding(.top, 4)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("MixedTenQuestionNumber")
            .accessibilityFocused($isFocused)
            .onAppear {
                whenNothingCoversTheScreen { isFocused = true }
            }
    }
}

/// FB-I: the end of a round of Mixed 10, with the score, such as "You got 8 out of 10!", and Play again, which starts
/// another round. VoiceOver moves to the score. Nothing here is saved; the points were given as each question was
/// answered.
struct MixedTenResult: View {
    let year: Int
    let score: Int
    let playAgain: () -> Void
    @State private var isSidebarOpen = false
    @State private var isPlayingAgain = false
    @EnvironmentObject var gameData: GameData
    @AccessibilityFocusState private var isScoreFocused: Bool

    var body: some View {
        ZStack {
            Color(hex: gameData.backgroundColourHex).opacity(gameData.backgroundOpacity)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                NavigationBar(Back: true, Points: true, isSidebarOpen: $isSidebarOpen)
                    .frame(maxWidth: .infinity)
                    .edgesIgnoringSafeArea(.top)
                    .padding(.top, UIScreen.main.bounds.height * 0.002)

                ScrollsIfNeeded {
                    VStack(spacing: 24) {
                        ScreenTitle(title: "Mixed 10", subtitle: "Year \(year)")

                        Text(MixedRound.result(score: score))
                            .scaledFont(size: Metrics.contentWidth * 0.08, maximum: 40)
                            .fontWeight(.bold)
                            .foregroundStyle(.onBackground)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("MixedTenScore")
                            .accessibilityFocused($isScoreFocused)

                        // Looks like Next Question and Enter, and acts on the first tap only.
                        Button {
                            guard !isPlayingAgain else { return }
                            isPlayingAgain = true
                            playAgain()
                        } label: {
                            Text("Play again")
                                .scaledFont(size: Metrics.contentWidth * 0.075,
                                            maximum: max(Metrics.contentWidth * 0.075, 40))
                                .fontWeight(.bold)
                                .foregroundStyle(.black)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 12)
                                .frame(minHeight: Metrics.minimumTapSize)
                                .buttonBox(Color.white, cornerRadius: Metrics.contentWidth * 0.015, tapMargin: 6)
                        }
                        .disabled(isPlayingAgain)
                        .accessibilityIdentifier("MixedTenPlayAgain")
                    }
                    .padding()
                    .readableColumn()
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            whenNothingCoversTheScreen { isScoreFocused = true }
        }
    }
}
