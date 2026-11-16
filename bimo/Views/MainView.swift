import SwiftUI
//頁面切換
private enum Page: String, CaseIterable {
    case focus = "Focus"
    case statistics = "Statistics"
}

struct MainView: View {
    @State private var page: Page = .focus

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                sidebarItem(.focus, icon: "timer")
                sidebarItem(.statistics, icon: "chart.bar.xaxis")
                Spacer()
               
            }
            .padding(20)
            .frame(width: 215, alignment: .leading)
            .frame(maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()
            Group {
                switch page {
                case .focus: FocusHome()
                case .statistics: StatisticsPage()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor))
        }
    }

    private func sidebarItem(_ destination: Page, icon: String) -> some View {
        Button { page = destination } label: {
            Label(destination.rawValue, systemImage: icon)
                .font(.system(size: 14, weight: page == destination ? .semibold : .regular))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(page == destination ? Palette.green.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 10))
                .foregroundStyle(page == destination ? Palette.darkGreen : Color.primary)
        }
        .buttonStyle(.plain)
    }
}
