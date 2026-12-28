
import SwiftUI
import AppKit
import WidgetKit

// MARK: - Legacy Timer Snapshot

// 用來讀取舊版 UserDefaults 資料

private struct TimerSnapshot: Codable {

    var plannedSeconds: Int
    var elapsedSeconds: Int
    var endDate: Date?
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

    // Widget 尚未交給 Statistics 的時間
    private var pendingFocusSeconds = 0

    // 舊版儲存位置，只用於資料遷移
    private let storageKey = "MyFocus.TimerSnapshot.v1"

    // MARK: - Timer Status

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

    // MARK: - Apply Shared Snapshot

    private func apply(_ snapshot: BimoTimerSnapshot) {

        let planned = max(
            60,
            min(snapshot.plannedSeconds, 1440 * 60)
        )

        selectedMinutes = planned / 60

        endDate = snapshot.endDate

        if let deadline = snapshot.endDate {

            remainingSeconds = max(
                0,
                Int(ceil(deadline.timeIntervalSinceNow))
            )

            elapsedSeconds = planned - remainingSeconds

        } else {

            elapsedSeconds = max(
                0,
                min(snapshot.elapsedSeconds, planned)
            )

            remainingSeconds = planned - elapsedSeconds
        }

        recordedSeconds = max(
            0,
            min(snapshot.recordedSeconds ?? 0, elapsedSeconds)
        )

        pendingFocusSeconds = max(
            0,
            snapshot.pendingFocusSeconds ?? 0
        )

        if isRunning {
            lastFinished = false
        }
    }

    // MARK: - Refresh Shared State

    private func refreshFromShared() {

        guard let snapshot = BimoSharedStorage.load()
        else {
            return
        }

        apply(snapshot)
    }

    // MARK: - Synchronize Pending Focus Time

    private func syncFromShared(using store: FocusStore) {

        refreshFromShared()

        guard pendingFocusSeconds > 0 else {
            return
        }

        // 將 Widget 尚未記錄的時間寫入 Statistics
        store.addSession(
            seconds: pendingFocusSeconds,
            at: Date()
        )

        pendingFocusSeconds = 0

        persist()
    }

    // MARK: - Set Minutes

    func setMinutes(_ minutes: Int) {

        refreshFromShared()

        guard !isRunning,
              !isPaused,
              (1...1440).contains(minutes)
        else {
            return
        }

        selectedMinutes = minutes
        remainingSeconds = minutes * 60
        elapsedSeconds = 0
        recordedSeconds = 0
        lastFinished = false

        persist(reloadWidget: true)
    }

    // MARK: - Start / Resume

    func start() {

        refreshFromShared()

        guard !isRunning,
              remainingSeconds > 0
        else {
            return
        }

        lastFinished = false

        endDate = Date().addingTimeInterval(
            TimeInterval(remainingSeconds)
        )

        persist(reloadWidget: true)
    }

    // MARK: - Pause & Save

    func pause(using store: FocusStore) {

        syncFromShared(using: store)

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

        saveUnrecordedTime(using: store)

        if remainingSeconds == 0 {
            finish()
        }

        persist(reloadWidget: true)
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

        store.addSession(
            seconds: newSeconds,
            at: Date()
        )

        recordedSeconds = elapsedSeconds
    }

    // MARK: - Reset

    func reset() {

        refreshFromShared()

        endDate = nil
        remainingSeconds = selectedMinutes * 60
        elapsedSeconds = 0
        recordedSeconds = 0
        lastFinished = false

        // 保留尚未寫入 Statistics 的時間
        persist(reloadWidget: true)
    }

    // MARK: - Timer Tick

    func tick(using store: FocusStore) {

        // 先確認 Widget 是否改變了計時狀態
        syncFromShared(using: store)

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

            saveUnrecordedTime(using: store)

            finish()

            return
        }

        persist()
    }

    // MARK: - Finish

    private func finish() {

        endDate = nil
        elapsedSeconds = 0
        recordedSeconds = 0
        pendingFocusSeconds = 0

        remainingSeconds = selectedMinutes * 60

        lastFinished = true

        NSSound.beep()

        persist(reloadWidget: true)
    }

    // MARK: - Restore

    func restoreIfNeeded(using store: FocusStore) {

        // 優先讀取 App Groups
        if let shared = BimoSharedStorage.load() {

            apply(shared)

            syncFromShared(using: store)

            tick(using: store)

            return
        }

        // 如果沒有共享資料，嘗試讀取舊版資料
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ),
        let saved = try? JSONDecoder().decode(
            TimerSnapshot.self,
            from: data
        )
        else {

            // 第一次使用時建立預設共享狀態
            persist(reloadWidget: true)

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

        remainingSeconds = plannedSeconds - elapsedSeconds

        endDate = saved.endDate

        pendingFocusSeconds = 0

        // 遷移到 App Groups
        persist(reloadWidget: true)

        tick(using: store)
    }

    // MARK: - Persist

    private func persist(
        reloadWidget: Bool = false
    ) {

        let snapshot = BimoTimerSnapshot(

            plannedSeconds: selectedMinutes * 60,

            elapsedSeconds: elapsedSeconds,

            endDate: endDate,

            recordedSeconds: recordedSeconds,

            pendingFocusSeconds: pendingFocusSeconds
        )

        BimoSharedStorage.save(snapshot)

        if reloadWidget {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
