import SwiftUI
enum Palette {
    static let green = Color(red: 0.20, green: 0.62, blue: 0.50)
    static let darkGreen = Color(red: 0.12, green: 0.48, blue: 0.39)
    static let muted = Color.secondary
    static let border = Color.black.opacity(0.07)
    static let card = Color(nsColor: .controlBackgroundColor)
}

func duration(_ seconds: Int) -> String {
    let hours = seconds / 3600
    let minutes = (seconds % 3600) / 60
    return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
}
