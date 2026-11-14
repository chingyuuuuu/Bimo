# bimo — macOS Pomodoro & To-Do

Open `bimo.xcodeproj` in Xcode, choose **My Mac**, press **⌘R**.
Requires macOS 14+, Xcode with a matching macOS SDK.

## Source organization

- `bimo/bimoApp.swift` — app entry point and shared objects
- `bimo/Views/MainView.swift` — navigation/sidebar
- `bimo/Views/FocusHome.swift` — left timer and right task list
- `bimo/Views/StatisticsPage.swift` — heatmap, weekly chart and history
- `bimo/Models/FocusStore.swift` — local JSON storage
- `bimo/Models/FocusTimer.swift` — timer logic and sleep recovery
- `bimo/Support/Theme.swift` — palette and formatting helper

The app has **two visible pages** (Focus, Statistics & History), but its interface is split into three main view files.

## Notes

- Focus time is saved after a complete session.
- Data is saved locally in `~/Library/Application Support/MyFocus/data.json` for compatibility with the earlier `MyFocus` project.
- The timer uses a new bundle ID (`com.example.bimo`), so previous active timer state in UserDefaults will not migrate. Completed focus sessions and tasks still load from the prior JSON location.
- This package was structurally checked but has **not** been compiled in Xcode in this Linux environment.
