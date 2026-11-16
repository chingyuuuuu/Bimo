import SwiftUI
//蕃茄鐘＋待辦事項
struct FocusHome: View {

    @EnvironmentObject private var store: FocusStore
    @EnvironmentObject private var timer: FocusTimer

    @State private var newTask = ""
    @State private var inputMinutes = "25"
    @AppStorage("bimo.focusGoal")
    private var focusGoal = "Bimo"

    @FocusState private var goalFocused: Bool

    @FocusState private var minutesFieldFocused: Bool

    private var weekInterval: DateInterval {
        Calendar.current.dateInterval(
            of: .weekOfYear,
            for: Date()
        ) ?? DateInterval(
            start: Date(),
            duration: 86400
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Personal Goal

            TextField(
                "What's your next goal?",
                text: $focusGoal
            )
            .textFieldStyle(.plain)
            .font(.system(size: 26, weight: .bold))
            .focused($goalFocused)
            .onSubmit {
                goalFocused = false
            }
            .padding(.horizontal, 36)
            .padding(.top, 30)
            .padding(.bottom, 18)

            // MARK: - Main Content

            HStack(alignment: .top, spacing: 16) {

                // MARK: - Focus Timer

                VStack(spacing: 25) {

                    ZStack {

                        Circle()
                            .stroke(
                                Color.gray.opacity(0.17),
                                lineWidth: 24
                            )

                        Circle()
                            .trim(
                                from: 0,
                                to: timer.progress
                            )
                            .stroke(
                                Palette.green,
                                style: StrokeStyle(
                                    lineWidth: 24,
                                    lineCap: .round
                                )
                            )
                            .rotationEffect(.degrees(-90))

                        VStack(spacing: 10) {

                            if timer.isRunning || timer.isPaused {

                                // 倒數時間
                                Text(
                                    timeString(
                                        timer.remainingSeconds
                                    )
                                )
                                .font(
                                    .system(
                                        size: 55,
                                        weight: .semibold,
                                        design: .rounded
                                    )
                                )
                                .monospacedDigit()
                                .minimumScaleFactor(0.6)
                                .lineLimit(1)

                            } else {

                                // 直接輸入分鐘數
                                TextField(
                                    "Minutes",
                                    text: $inputMinutes
                                )
                                .textFieldStyle(.plain)
                                .font(
                                    .system(
                                        size: 60,
                                        weight: .semibold,
                                        design: .rounded
                                    )
                                )
                                .monospacedDigit()
                                .multilineTextAlignment(.center)
                                .frame(width: 230)
                                .focused($minutesFieldFocused)
                                .onSubmit {
                                    applyMinutes()
                                    minutesFieldFocused = false
                                }
                                .onChange(
                                    of: minutesFieldFocused
                                ) { _, focused in
                                    if !focused {
                                        applyMinutes()
                                    }
                                }

                            }

                            Text(
                                timer.isRunning
                                ? "Focusing…"
                                : timer.isPaused
                                ? "Paused"
                                : "Focus"
                            )
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 320, height: 320)

                    // MARK: - Start / Pause / Reset

                    HStack(spacing: 18) {

                        Button {

                            if timer.isRunning {
                                timer.pause(using: store)
                            } else {
                                if !timer.isPaused {
                                    applyMinutes()
                                    minutesFieldFocused = false
                                }

                                timer.start()
                            }

                        } label: {

                            Label(
                                timer.isRunning
                                ? "Pause"
                                : timer.isPaused
                                ? "Resume"
                                : "Start",
                                systemImage: timer.isRunning
                                ? "pause.fill"
                                : "play.fill"
                            )
                            .frame(minWidth: 98)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Palette.darkGreen)

                        Button {

                            timer.reset()
                            inputMinutes = String(
                                timer.selectedMinutes
                            )
                            minutesFieldFocused = false

                        } label: {

                            Label(
                                "Reset",
                                systemImage: "arrow.counterclockwise"
                            )
                        }
                        .buttonStyle(.bordered)
                    }

                    if timer.lastFinished {
                        Text(
                            "Session complete! Saved to history."
                        )
                        .font(.caption)
                        .foregroundStyle(Palette.darkGreen)
                    }

                }
                .frame(width: 430)
                

                // MARK: - To-Do List

                VStack(
                    alignment: .leading,
                    spacing: 18
                ) {

                    Text("To-Do List")
                        .font(.title2.bold())

                    ScrollView {

                        LazyVStack(
                            alignment: .leading,
                            spacing: 15
                        ) {

                            ForEach(store.tasks) { task in

                                HStack(
                                    alignment: .center,
                                    spacing: 12
                                ) {

                                    Button {
                                        store.toggleTask(task.id)
                                    } label: {

                                        Image(
                                            systemName:
                                                task.completed
                                                ? "checkmark.circle.fill"
                                                : "circle"
                                        )
                                        .font(.title3)
                                        .foregroundStyle(
                                            task.completed
                                            ? Palette.darkGreen
                                            : Color.secondary
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    Text(task.name)
                                        .strikethrough(
                                            task.completed
                                        )
                                        .foregroundStyle(
                                            task.completed
                                            ? Color.secondary
                                            : Color.primary
                                        )
                                        .frame(
                                            maxWidth: .infinity,
                                            alignment: .leading
                                        )

                                    Button(role: .destructive) {
                                        store.removeTask(task.id)
                                    } label: {

                                        Image(systemName: "xmark")
                                            .font(.caption)
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(.tertiary)
                                }

                                Divider()
                                    .opacity(0.35)
                            }
                        }
                    }
                    .frame(
                        height: min(CGFloat(store.tasks.count) * 60, 220)
                    )
                    // MARK: - Add Task

                    HStack {

                        Image(systemName: "plus")
                            .foregroundStyle(.secondary)

                        TextField(
                            "Add task, then press Return",
                            text: $newTask
                        )
                        .textFieldStyle(.plain)
                        .onSubmit(addTask)

                        Button("Add") {
                            addTask()
                        }
                        .buttonStyle(.borderless)
                        .disabled(
                            newTask
                                .trimmingCharacters(
                                    in: .whitespaces
                                )
                                .isEmpty
                        )
                    }
                    .padding(12)
                    .background(
                        Palette.green.opacity(0.06),
                        in: RoundedRectangle(
                            cornerRadius: 10
                        )
                    )

                }
                .frame(
                    maxWidth: 280,
                    maxHeight: .infinity,
                    alignment: .topLeading
                )

            }
            .padding(36)
            .frame(maxHeight: .infinity)

            Divider()

            // MARK: - Bottom Statistics

            HStack {

                metric(
                    duration(
                        store.seconds(on: Date())
                    ),
                    "Today's Focus"
                )

                Spacer()

                metric(
                    duration(
                        store.seconds(in: weekInterval)
                    ),
                    "This Week"
                )

                Spacer()

                metric(
                    "\(store.completedTasksCount)",
                    "Completed Tasks"
                )
            }
            .padding(.horizontal, 70)
            .padding(.vertical, 24)
        }
        .onAppear {
            inputMinutes = String(
                timer.selectedMinutes
            )
        }
        .onChange(of: timer.selectedMinutes) { _, value in
            if !minutesFieldFocused {
                inputMinutes = String(value)
            }
        }
    }

    // MARK: - Apply Custom Minutes

    private func applyMinutes() {

        guard !timer.isRunning,
              !timer.isPaused
        else { return }

        guard let minutes = Int(
            inputMinutes.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        ),
        (1...1440).contains(minutes)
        else {

            inputMinutes = String(
                timer.selectedMinutes
            )
            return
        }

        timer.setMinutes(minutes)

        inputMinutes = String(
            timer.selectedMinutes
        )
    }

    // MARK: - Format Time

    private func timeString(_ seconds: Int) -> String {

        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remaining = seconds % 60

        if hours > 0 {
            return String(
                format: "%02d:%02d:%02d",
                hours,
                minutes,
                remaining
            )
        }

        return String(
            format: "%02d:%02d",
            minutes,
            remaining
        )
    }

    // MARK: - Add Task

    private func addTask() {
        store.addTask(newTask)
        newTask = ""
    }

    // MARK: - Metric

    private func metric(
        _ value: String,
        _ caption: String
    ) -> some View {

        VStack(spacing: 5) {

            Text(value)
                .font(.title2.bold())
                .monospacedDigit()

            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
