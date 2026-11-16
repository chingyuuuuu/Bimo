
import SwiftUI
import Combine

// App 入口
@main
struct bimoApp: App {

    @StateObject private var model = FocusStore()
    @StateObject private var timer = FocusTimer()

    private var menuBarTime: String {
        let minutes = max(0, timer.remainingSeconds + 59) / 60

        if minutes >= 60 {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60

            return "\(hours)h \(remainingMinutes)m"
        }

        return "\(minutes)m"
    }

    var body: some Scene {

        WindowGroup {
            MainView()
                .environmentObject(model)
                .environmentObject(timer)
                .frame(minWidth: 990, minHeight: 650)
                .onAppear {
                    timer.restoreIfNeeded(using: model)
                }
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

        // MARK: - Menu Bar
        MenuBarExtra {
            EmptyView()
        } label: {
            Text(menuBarTime)
                .monospacedDigit()
        }
    }
}
