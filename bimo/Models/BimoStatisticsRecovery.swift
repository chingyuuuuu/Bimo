
import Foundation

// MARK: - Recover Focus Time From Widget

enum BimoStatisticsRecovery {

    static func recover(using store: FocusStore) {

        // 1. Read timer data shared with Widget
        guard var snapshot = BimoSharedStorage.load() else {
            return
        }

        // 2. Time already measured by Widget
        let pendingSeconds = max(
            0,
            snapshot.pendingFocusSeconds ?? 0
        )

        // 3. Check whether a running timer expired
        var finishedSeconds = 0
        var finishedAt: Date?

        if let endDate = snapshot.endDate,
           endDate <= Date() {

            let plannedSeconds = max(
                0,
                snapshot.plannedSeconds
            )

            let alreadyRecorded = max(
                0,
                snapshot.recordedSeconds ?? 0
            )

            // Only count the part not previously recorded
            finishedSeconds = max(
                0,
                plannedSeconds - alreadyRecorded
            )

            finishedAt = endDate

            // Reset completed timer
            snapshot.endDate = nil
            snapshot.elapsedSeconds = 0
            snapshot.recordedSeconds = 0
        }

        // 4. Nothing new to record
        guard pendingSeconds > 0 ||
              finishedSeconds > 0 ||
              finishedAt != nil else {
            return
        }

        // 5. Save time accumulated by Widget
        if pendingSeconds > 0 {

            store.addSession(
                seconds: pendingSeconds,
                at: Date()
            )
        }

        // 6. Save the unrecorded portion
        // of the completed timer
        if finishedSeconds > 0 {

            store.addSession(
                seconds: finishedSeconds,
                at: finishedAt ?? Date()
            )
        }

        // 7. Clear pending time
        snapshot.pendingFocusSeconds = 0

        // 8. Save updated shared state
        BimoSharedStorage.save(snapshot)
    }
}
