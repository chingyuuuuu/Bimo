
import SwiftUI
import Combine

@main
struct bimoApp: App {

    @StateObject private var model = FocusStore()
    @StateObject private var timer = FocusTimer()

    var body: some Scene {

        WindowGroup {

            MainView()
                .environmentObject(model)
                .environmentObject(timer)
                .frame(minWidth: 990, minHeight: 650)

                
                .onAppear {

                    // 1. 補記 Widget 已完成的專注時間
                    BimoStatisticsRecovery.recover(using: model)

                    // 2. 恢復計時器狀態
                    timer.restoreIfNeeded(using: model)

                    // 3. 確認通知權限
                    Task {

                        let granted =
                            await BimoNotificationManager.requestAuthorization()

                        guard granted else {
                            return
                        }

                        // 4. 如果計時器仍在運行，安排完成通知
                        if let endDate = timer.endDate,
                           endDate > Date() {

                            await BimoNotificationManager.scheduleCompletion(
                                at: endDate
                            )
                        }
                    }
                }


                // 監聽計時器的開始、暫停和重設
                .onChange(of: timer.endDate) { _, newEndDate in

                    if let endDate = newEndDate {

                        Task {
                            await BimoNotificationManager
                                .scheduleCompletion(at: endDate)
                        }

                    } else {

                        BimoNotificationManager.cancelCompletion()
                    }
                }

                // 每秒更新計時器
                .onReceive(
                    Timer.publish(
                        every: 1,
                        on: .main,
                        in: .common
                    ).autoconnect()
                ) { _ in

                    timer.tick(using: model)
                }
        }
        .defaultSize(width: 1150, height: 760)
    }
}
