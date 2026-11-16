
import SwiftUI

// MARK: - Task Model

struct FocusTask: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var completed: Bool = false
    var completedAt: Date? = nil
}

// MARK: - Old Session Model
// 只用來轉換舊資料

private struct FocusSession: Codable {
    var finishedAt: Date
    var seconds: Int
}

// MARK: - JSON Data

private struct StoredData: Codable {
    var tasks: [FocusTask]

    // 新格式：日期 -> 每日總秒數
    var dailySeconds: [String: Int]?

    // 舊格式：用於首次資料轉換
    var sessions: [FocusSession]?
}

// MARK: - Focus Store

final class FocusStore: ObservableObject {

    @Published private(set) var tasks: [FocusTask] = []

    @Published private(set) var dailySeconds: [String: Int] = [:]

    // MARK: - Storage Location

    private var fileURL: URL {
        let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]

        return base
            .appendingPathComponent(
                "MyFocus",
                isDirectory: true
            )
            .appendingPathComponent("data.json")
    }

    // MARK: - Date Formatter

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(
            identifier: .gregorian
        )
        formatter.locale = Locale(
            identifier: "en_US_POSIX"
        )
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private func dateKey(_ date: Date) -> String {
        Self.dayFormatter.string(from: date)
    }

    // MARK: - Initialization

    init() {
        load()
    }

    // MARK: - Load Data

    private func load() {
        guard FileManager.default.fileExists(
            atPath: fileURL.path
        ) else {
            return
        }

        do {
            let data = try Data(contentsOf: fileURL)

            let stored = try JSONDecoder().decode(
                StoredData.self,
                from: data
            )

            tasks = stored.tasks

            // 已經是新版資料
            if let savedDays = stored.dailySeconds {
                dailySeconds = savedDays
                return
            }

            // 舊版 Session -> 每天一筆
            var converted: [String: Int] = [:]

            for session in stored.sessions ?? [] {
                guard session.seconds > 0 else {
                    continue
                }

                let key = dateKey(session.finishedAt)

                converted[key, default: 0] += session.seconds
            }

            dailySeconds = converted

            // 首次轉換前先備份舊 JSON
            let backupURL = fileURL
                .deletingLastPathComponent()
                .appendingPathComponent(
                    "data.sessions-backup.json"
                )

            let manager = FileManager.default

            if !manager.fileExists(
                atPath: backupURL.path
            ) {
                try manager.copyItem(
                    at: fileURL,
                    to: backupURL
                )
            }

            // 轉換完成後寫成新格式
            save()

        } catch {
            NSLog(
                "bimo: Failed to load or migrate data: %@",
                error.localizedDescription
            )
        }
    }

    // MARK: - Save Data

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            let stored = StoredData(
                tasks: tasks,
                dailySeconds: dailySeconds,
                sessions: nil
            )

            let data = try JSONEncoder().encode(
                stored
            )

            try data.write(
                to: fileURL,
                options: .atomic
            )

        } catch {
            NSLog(
                "bimo: Failed to save data: %@",
                error.localizedDescription
            )
        }
    }

    // MARK: - Save Focus Time

    // 保留 addSession 名稱，讓 FocusTimer 不需要改
    func addSession(
        seconds: Int,
        at date: Date = Date()
    ) {
        guard seconds > 0 else { return }

        let key = dateKey(date)

        // 今天已有紀錄就累加
        // 沒有紀錄就從 0 開始
        dailySeconds[key, default: 0] += seconds

        save()
    }

    // MARK: - Daily Statistics

    func seconds(on date: Date) -> Int {
        dailySeconds[dateKey(date), default: 0]
    }

    // MARK: - Weekly / Monthly Statistics

    func seconds(in interval: DateInterval) -> Int {
        dailySeconds.reduce(0) { total, entry in

            let (key, seconds) = entry

            guard let date = Self.dayFormatter.date(
                from: key
            ) else {
                return total
            }

            if interval.contains(date) {
                return total + seconds
            }

            return total
        }
    }

    // MARK: - Add Task

    func addTask(_ name: String) {
        let trimmed = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmed.isEmpty else { return }

        tasks.append(
            FocusTask(name: trimmed)
        )

        save()
    }

    // MARK: - Toggle Task

    func toggleTask(_ id: UUID) {
        guard let index = tasks.firstIndex(
            where: { $0.id == id }
        ) else {
            return
        }

        tasks[index].completed.toggle()

        tasks[index].completedAt =
            tasks[index].completed ? Date() : nil

        save()
    }

    // MARK: - Remove Task

    func removeTask(_ id: UUID) {
        tasks.removeAll { $0.id == id }
        save()
    }

    // MARK: - Completed Tasks

    var completedTasksCount: Int {
        tasks.filter(\.completed).count
    }
}
