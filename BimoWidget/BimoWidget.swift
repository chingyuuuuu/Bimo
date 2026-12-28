
import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Provider

struct Provider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(
            date: Date(),
            configuration: ConfigurationAppIntent(),
            snapshot: BimoTimerSnapshot(
                plannedSeconds: 25 * 60,
                elapsedSeconds: 0,
                endDate: nil,
                recordedSeconds: 0,
                pendingFocusSeconds: 0
            )
        )
    }

    func snapshot(
        for configuration: ConfigurationAppIntent,
        in context: Context
    ) async -> SimpleEntry {
        SimpleEntry(
            date: Date(),
            configuration: configuration,
            snapshot: BimoSharedStorage.load()
        )
    }

    func timeline(
        for configuration: ConfigurationAppIntent,
        in context: Context
    ) async -> Timeline<SimpleEntry> {

        let entry = SimpleEntry(
            date: Date(),
            configuration: configuration,
            snapshot: BimoSharedStorage.load()
        )

        return Timeline(
            entries: [entry],
            policy: .after(
                Date().addingTimeInterval(60)
            )
        )
    }
}

// MARK: - Timeline Entry

struct SimpleEntry: TimelineEntry {
    let date: Date
    let configuration: ConfigurationAppIntent
    let snapshot: BimoTimerSnapshot?
}

// MARK: - Custom Progress Bar

private struct BimoProgressViewStyle: ProgressViewStyle {

    let tint: Color

    func makeBody(
        configuration: Configuration
    ) -> some View {

        GeometryReader { geometry in

            let progress = CGFloat(
                min(
                    max(
                        configuration.fractionCompleted ?? 0,
                        0
                    ),
                    1
                )
            )

            ZStack(alignment: .leading) {

                Capsule()
                    .fill(Color.white.opacity(0.22))

                Capsule()
                    .fill(tint)
                    .frame(
                        width: geometry.size.width * progress
                    )
            }
        }
        .frame(height: 8)
    }
}

// MARK: - Widget View

struct BimoWidgetEntryView: View {

    var entry: Provider.Entry

    // MARK: - Colors

    private var bimoGreen: Color {
        Color(
            red: 0.15,
            green: 0.60,
            blue: 0.43
        )
    }

    private var backgroundColor: Color {
        Color.black
    }
    // MARK: - Body

    var body: some View {

        VStack(
            alignment: .center,
            spacing: 20
        ) {

            // Timer

            Group {
                if let snapshot = entry.snapshot {
                    timerDisplay(snapshot)
                } else {
                    Text("25:00")
                        .font(.system(
                            size: 36,
                            weight: .medium,
                            design: .rounded
                        ))
                        .monospacedDigit()
                        .frame(
                            width: 240,
                            height: 56
                        )
                }
            }
            .frame(maxWidth: .infinity)

            // Progress Bar

            progressBar
                .frame(height: 8)
                .frame(maxWidth: .infinity)

            // Controls

            controls
                .frame(maxWidth: .infinity)
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .center
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .tint(bimoGreen)
        .containerBackground(for: .widget) {
            backgroundColor
        }
    }

    // MARK: - Timer Display

    private func timerDisplay(
        _ snapshot: BimoTimerSnapshot
    ) -> some View {

        Group {
            if let deadline = snapshot.endDate,
               deadline > Date() {

                Text(
                    timerInterval: Date()...deadline,
                    countsDown: true
                )

            } else {

                Text(
                    formatTime(snapshot.remainingSeconds)
                )
            }
        }
        .font(.system(
            size: 36,
            weight: .medium,
            design: .rounded
        ))
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .frame(
            width: 240,
            height: 56,
            alignment: .center
        )
        .frame(
            maxWidth: .infinity,
            alignment: .center
        )
    }

    // MARK: - Progress Bar

    @ViewBuilder
    private var progressBar: some View {

        if let snapshot = entry.snapshot {

            if let deadline = snapshot.endDate,
               deadline > Date() {

                let startDate = deadline.addingTimeInterval(
                    -TimeInterval(snapshot.plannedSeconds)
                )

                ProgressView(
                    timerInterval: startDate...deadline,
                    countsDown: false
                )
                .progressViewStyle(
                    BimoProgressViewStyle(tint: bimoGreen)
                )

            } else {

                ProgressView(
                    value: progressValue(snapshot)
                )
                .progressViewStyle(
                    BimoProgressViewStyle(tint: bimoGreen)
                )
            }

        } else {

            ProgressView(value: 0)
                .progressViewStyle(
                    BimoProgressViewStyle(tint: bimoGreen)
                )
        }
    }

    // MARK: - Controls

    @ViewBuilder
    private var controls: some View {

        HStack(
            alignment: .center,
            spacing: 8
        ) {

            if entry.snapshot?.isRunning == true {

                Button(intent: PauseFocusIntent()) {
                    Label(
                        "Pause",
                        systemImage: "pause.fill"
                    )
                    .font(.system(
                        size: 12,
                        weight: .medium
                    ))
                    .frame(width: 84, height: 28)
                }

            } else {

                Button(intent: StartFocusIntent()) {
                    Label(
                        entry.snapshot?.isPaused == true
                            ? "Resume"
                            : "Start",
                        systemImage: "play.fill"
                    )
                    .font(.system(
                        size: 12,
                        weight: .medium
                    ))
                    .frame(width: 84, height: 28)
                }
            }

            Button(intent: ResetFocusIntent()) {
                Image(
                    systemName: "arrow.counterclockwise"
                )
                .font(.system(
                    size: 12,
                    weight: .medium
                ))
                .frame(width: 28, height: 28)
            }
            .accessibilityLabel("Reset")
        }
        .controlSize(.small)
        .frame(
            maxWidth: .infinity,
            alignment: .center
        )
    }

    // MARK: - Progress Calculation

    private func progressValue(
        _ snapshot: BimoTimerSnapshot
    ) -> Double {

        guard snapshot.plannedSeconds > 0 else {
            return 0
        }

        let completed =
            snapshot.plannedSeconds -
            snapshot.remainingSeconds

        return min(
            1,
            max(
                0,
                Double(completed) /
                Double(snapshot.plannedSeconds)
            )
        )
    }

    // MARK: - Format Time

    private func formatTime(
        _ seconds: Int
    ) -> String {

        let minutes = max(0, seconds) / 60
        let remaining = max(0, seconds) % 60

        return String(
            format: "%02d:%02d",
            minutes,
            remaining
        )
    }
}

// MARK: - Widget Configuration

struct BimoWidget: Widget {

    let kind: String = "BimoWidget"

    var body: some WidgetConfiguration {

        AppIntentConfiguration(
            kind: kind,
            intent: ConfigurationAppIntent.self,
            provider: Provider()
        ) { entry in

            BimoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Bimo Focus Timer")
        .description("Your personal focus timer.")
        .supportedFamilies([
            .systemMedium
        ])
    }
}
