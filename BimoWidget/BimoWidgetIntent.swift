
import AppIntents
import Foundation
import WidgetKit

// MARK: - Load Shared Timer

private func loadTimerSnapshot() -> BimoTimerSnapshot {

    if let snapshot = BimoSharedStorage.load() {
        return snapshot
    }

    return BimoTimerSnapshot(
        plannedSeconds: 25 * 60,
        elapsedSeconds: 0,
        endDate: nil,
        recordedSeconds: 0,
        pendingFocusSeconds: 0
    )
}

// MARK: - Start / Resume

struct StartFocusIntent: AppIntent {

    static var title: LocalizedStringResource = "Start / Resume"

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {

        var snapshot = loadTimerSnapshot()

        // 已經在計時，不重複啟動
        guard snapshot.endDate == nil else {
            return .result()
        }

        let planned = max(
            60,
            min(snapshot.plannedSeconds, 1440 * 60)
        )

        snapshot.plannedSeconds = planned

        var remaining = max(
            0,
            planned - snapshot.elapsedSeconds
        )

        // 如果上一輪已經結束，先保留尚未記錄的時間
        if remaining == 0 {

            let unrecorded = max(
                0,
                planned - (snapshot.recordedSeconds ?? 0)
            )

            snapshot.pendingFocusSeconds =
                (snapshot.pendingFocusSeconds ?? 0) + unrecorded

            snapshot.elapsedSeconds = 0
            snapshot.recordedSeconds = 0

            remaining = planned
        }

        snapshot.endDate = Date().addingTimeInterval(
            TimeInterval(remaining)
        )

        BimoSharedStorage.save(snapshot)
        if let endDate = snapshot.endDate {
            await BimoNotificationManager.scheduleCompletion(
                at: endDate
            )
        }

        WidgetCenter.shared.reloadAllTimelines()

        return .result()
    }
}

// MARK: - Pause

struct PauseFocusIntent: AppIntent {

    static var title: LocalizedStringResource = "Pause"

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {

        var snapshot = loadTimerSnapshot()

        guard let deadline = snapshot.endDate else {
            return .result()
        }

        let remaining = max(
            0,
            Int(ceil(deadline.timeIntervalSinceNow))
        )

        let elapsed = max(
            0,
            snapshot.plannedSeconds - remaining
        )

        // 只計算尚未記錄的時間
        let recorded = snapshot.recordedSeconds ?? 0

        let newSeconds = max(
            0,
            elapsed - recorded
        )

        snapshot.pendingFocusSeconds =
            (snapshot.pendingFocusSeconds ?? 0) + newSeconds

        snapshot.endDate = nil

        if remaining == 0 {

            // 倒數完成
            snapshot.elapsedSeconds = 0
            snapshot.recordedSeconds = 0

        } else {

            snapshot.elapsedSeconds = elapsed
            snapshot.recordedSeconds = elapsed
        }

        BimoSharedStorage.save(snapshot)
        BimoNotificationManager.cancelCompletion()

        WidgetCenter.shared.reloadAllTimelines()

        return .result()
    }
}

// MARK: - Reset

struct ResetFocusIntent: AppIntent {

    static var title: LocalizedStringResource = "Reset"

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {

        var snapshot = loadTimerSnapshot()

        // 重設目前計時狀態
        snapshot.endDate = nil
        snapshot.elapsedSeconds = 0
        snapshot.recordedSeconds = 0

        // 保留先前尚未寫入 Statistics 的時間
        snapshot.pendingFocusSeconds =
            snapshot.pendingFocusSeconds ?? 0

        BimoSharedStorage.save(snapshot)
        BimoNotificationManager.cancelCompletion()

        WidgetCenter.shared.reloadAllTimelines()

        return .result()
    }
}
