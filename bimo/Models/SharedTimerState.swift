
import Foundation

// MARK: - Shared Timer Snapshot

struct BimoTimerSnapshot: Codable {

    var plannedSeconds: Int
    var elapsedSeconds: Int
    var endDate: Date?
    var recordedSeconds: Int?

    // 尚未寫入 Statistics 的專注秒數
    var pendingFocusSeconds: Int? = 0

    // MARK: - Remaining Time

    var remainingSeconds: Int {

        if let endDate {
            return max(
                0,
                Int(ceil(endDate.timeIntervalSinceNow))
            )
        }

        return max(
            0,
            plannedSeconds - elapsedSeconds
        )
    }

    // MARK: - Timer Status

    var isRunning: Bool {
        endDate != nil
    }

    var isPaused: Bool {
        endDate == nil &&
        elapsedSeconds > 0 &&
        remainingSeconds > 0
    }
}

// MARK: - Shared Storage

enum BimoSharedStorage {

    static let appGroupID =
        "group.com.example.bimo"

    static let timerStorageKey =
        "Bimo.TimerSnapshot.v1"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    // MARK: - Save

    static func save(_ snapshot: BimoTimerSnapshot) {

        guard let defaults,
              let data = try? JSONEncoder().encode(snapshot)
        else {
            return
        }

        defaults.set(
            data,
            forKey: timerStorageKey
        )
    }

    // MARK: - Load

    static func load() -> BimoTimerSnapshot? {

        guard let data = defaults?.data(
            forKey: timerStorageKey
        ) else {
            return nil
        }

        return try? JSONDecoder().decode(
            BimoTimerSnapshot.self,
            from: data
        )
    }

    // MARK: - Update

    static func update(
        _ action: (inout BimoTimerSnapshot) -> Void
    ) -> BimoTimerSnapshot? {

        guard var snapshot = load() else {
            return nil
        }

        action(&snapshot)

        save(snapshot)

        return snapshot
    }

    // MARK: - Clear

    static func clear() {

        defaults?.removeObject(
            forKey: timerStorageKey
        )
    }
}
