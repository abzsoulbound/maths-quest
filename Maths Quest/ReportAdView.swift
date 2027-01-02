import SwiftUI

/// What was wrong with an ad. Choosing one of these means a child never has to type anything.
enum AdProblem: String, CaseIterable, Identifiable {
    case scary = "It was scary or upsetting"
    case rude = "It was rude or unkind"
    case forGrownUps = "It was for grown-ups"
    case wouldNotClose = "It wouldn't close"
    case openedSomething = "It opened something I didn't want"
    case somethingElse = "Something else"

    var id: String { rawValue }

    /// The report as it's stored, in the same collection as Feedback. `adID` is Google's code for the ad that was
    /// shown, which finds that ad in AdMob. It says nothing about who saw it.
    func report(adID: String?) -> String {
        "[Ad report] \(rawValue). Ad: \(adID ?? "not known")"
    }
}

/// Opened from Settings, to tell us about an ad that wasn't right for children.
struct ReportAdView: View {
    static let explanation = "Was an ad not right for children? Choose what was wrong. You can ask a grown-up to help."
    static let privacyNote = "This sends your choice and a code for the last ad shown. It doesn't send your name."

    enum SendStatus: Equatable {
        case nothingChosen, sending, failed, sent

        var message: String {
            switch self {
            case .nothingChosen: "Please choose what was wrong first."
            case .sending: "Sending…"
            case .failed: "That didn't send. Check the internet and try again."
            case .sent: "Thank you! Your report was sent."
            }
        }

        var tone: StatusBanner.Tone {
            switch self {
            case .nothingChosen, .sending: .information
            case .failed: .problem
            case .sent: .success
            }
        }
    }

    @State private var problem: AdProblem?
    /// The report being sent, kept after a failure so that trying again can't store it twice.
    @State private var unsent: FeedbackMessage?
    @State private var status: SendStatus?
    /// Counts the messages, so the same one twice is read out again.
    @State private var statusCount = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        FormScreen(selectedTab: "Settings", reveal: statusCount == 0 ? nil : AnyHashable(statusCount)) {
            ScreenTitle(title: "Report an ad")

            VStack(alignment: .leading, spacing: 12) {
                Text(Self.explanation)
                    .scaledFont(size: 18, maximum: 30)
                    .foregroundStyle(.cardWords)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(AdProblem.allCases) { choice in
                    choiceButton(choice)
                }

                Text(Self.privacyNote)
                    .scaledFont(size: 16, maximum: 28)
                    .foregroundStyle(.cardQuietWords)
                    .fixedSize(horizontal: false, vertical: true)

                Button("Send report") { send() }
                    .buttonStyle(FilledButtonStyle())
                    .frame(maxWidth: .infinity)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()

            if let status {
                StatusBanner(message: status.message, tone: status.tone).id(statusCount)
            }
        }
    }

    private func choiceButton(_ choice: AdProblem) -> some View {
        Button {
            guard status != .sending else { return }
            problem = choice
            withAnimation(reduceMotion ? nil : .default) { status = nil }
        } label: {
            HStack(spacing: 12) {
                // A tick as well as a colour, so the colour is never the only sign.
                Image(systemName: problem == choice ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(problem == choice ? AnyShapeStyle(CardColour.cardAccent) : AnyShapeStyle(CardColour.cardQuietWords))
                    .accessibilityHidden(true)
                Text(choice.rawValue)
                    .foregroundStyle(.cardWords)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scaledFont(size: 20, maximum: 30)
            .frame(minHeight: Metrics.minimumTapSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(problem == choice ? .isSelected : [])
    }

    private func send() {
        guard status != .sending else { return }
        guard let problem else {
            show(.nothingChosen)
            return
        }
        let text = problem.report(adID: AdManager.shared.lastShownAdID)
        let message = unsent?.text == text ? unsent! : FeedbackMessage(text: text)
        unsent = message
        show(.sending)
        Task {
            if await FeedbackSender.send(message) {
                unsent = nil
                self.problem = nil
                show(.sent)
            } else {
                show(.failed)
            }
        }
    }

    private func show(_ newStatus: SendStatus) {
        statusCount += 1
        withAnimation(reduceMotion ? nil : .default) { status = newStatus }
    }
}
