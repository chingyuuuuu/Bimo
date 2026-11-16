import SwiftUI
import AppKit
//計時功能

// MARK: - Timer Snapshot

private struct TimerSnapshot: Codable {
    var plannedSeconds: Int
    var elapsedSeconds: Int
    var endDate: Date?

    // 已經儲存到 Statistics 的秒數
    var recordedSeconds: Int?
}

// MARK: - Focus Timer

final class FocusTimer: ObservableObject {

    @Published private(set) var selectedMinutes = 25
    @Published private(set) var remainingSeconds = 25 * 60
    @Published private(set) var elapsedSeconds = 0
    @Published private(set) var endDate: Date? = nil
    @Published private(set) var lastFinished = false

    // 避免 Pause / Resume 重複統計
    @Published private(set) var recordedSeconds = 0

    private let storageKey = "MyFocus.TimerSnapshot.v1"

    var isRunning: Bool {
        endDate != nil
    }

    var isPaused: Bool {
        endDate == nil &&
        elapsedSeconds > 0 &&
        remainingSeconds > 0
    }

    var progress: Double {
        let total = Double(selectedMinutes * 60)

        return total > 0
            ? Double(remainingSeconds) / total
            : 1
    }

    // MARK: - Set Minutes

    func setMinutes(_ minutes: Int) {
        guard !isRunning,
              !isPaused,
              (1...1440).contains(minutes)
        else { return }

        selectedMinutes = minutes
        remainingSeconds = minutes * 60
        elapsedSeconds = 0
        recordedSeconds = 0
        lastFinished = false

        persist()
    }

    // MARK: - Start / Resume

    func start() {
        guard !isRunning,
              remainingSeconds > 0
        else { return }

        lastFinished = false

        endDate = Date().addingTimeInterval(
            TimeInterval(remainingSeconds)
        )

        persist()
    }

    // MARK: - Pause & Save

    func pause(using store: FocusStore) {

        guard let deadline = endDate else {
            return
        }

        remainingSeconds = max(
            0,
            Int(ceil(deadline.timeIntervalSinceNow))
        )

        elapsedSeconds =
            selectedMinutes * 60 - remainingSeconds

        endDate = nil

        // 只儲存這一次新增的專注時間
        saveUnrecordedTime(using: store)

        if remainingSeconds == 0 {
            finish()
        }

        persist()
    }

    // MARK: - Save Focus Time

    private func saveUnrecordedTime(
        using store: FocusStore
    ) {

        let newSeconds = max(
            0,
            elapsedSeconds - recordedSeconds
        )

        guard newSeconds > 0 else {
            return
        }

        // 將新增加的時間存入 Statistics
        store.addSession(
            seconds: newSeconds,
            at: Date()
        )

        // 更新已儲存的秒數
        recordedSeconds = elapsedSeconds
    }

    // MARK: - Reset

    func reset() {

        endDate = nil
        remainingSeconds = selectedMinutes * 60

        elapsedSeconds = 0
        recordedSeconds = 0
        lastFinished = false

        persist()
    }

    // MARK: - Timer Tick

    func tick(using store: FocusStore) {

        guard let deadline = endDate else {
            return
        }

        let left = max(
            0,
            Int(ceil(deadline.timeIntervalSinceNow))
        )

        remainingSeconds = left

        elapsedSeconds =
            selectedMinutes * 60 - left

        if left == 0 {

            endDate = nil

            // 倒數完成時，只儲存尚未記錄的時間
            saveUnrecordedTime(using: store)

            finish()
        }

        persist()
    }

    // MARK: - Finish

    private func finish() {

        endDate = nil
        elapsedSeconds = 0
        recordedSeconds = 0

        remainingSeconds = selectedMinutes * 60

        lastFinished = true

        NSSound.beep()
    }

    // MARK: - Restore

    func restoreIfNeeded(using store: FocusStore) {

        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ),
        let saved = try? JSONDecoder().decode(
            TimerSnapshot.self,
            from: data
        ) else {
            return
        }

        let plannedSeconds = max(
            60,
            min(saved.plannedSeconds, 1440 * 60)
        )

        selectedMinutes = plannedSeconds / 60

        elapsedSeconds = max(
            0,
            min(saved.elapsedSeconds, plannedSeconds)
        )

        recordedSeconds = max(
            0,
            min(saved.recordedSeconds ?? 0, elapsedSeconds)
        )

        remainingSeconds =
            plannedSeconds - elapsedSeconds

        endDate = saved.endDate

        tick(using: store)
    }

    // MARK: - Persist

    private func persist() {

        let snapshot = TimerSnapshot(
            plannedSeconds: selectedMinutes * 60,
            elapsedSeconds: elapsedSeconds,
            endDate: endDate,
            recordedSeconds: recordedSeconds
        )

        if let data = try? JSONEncoder().encode(snapshot) {

            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
        }
    }
}
 
