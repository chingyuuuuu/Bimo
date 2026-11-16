
import SwiftUI
import Charts

// MARK: - Daily Statistics

private struct DayPoint: Identifiable {
    let date: Date
    let seconds: Int

    var id: Date { date }
}

// MARK: - Statistics Page

struct StatisticsPage: View {

    @EnvironmentObject private var store: FocusStore

    @State private var selectedMonth = Date()
    @State private var selectedDay = Date()

    private let cal = Calendar.current

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 7),
        count: 7
    )

    // MARK: - Month Interval

    private var monthInterval: DateInterval {
        cal.dateInterval(
            of: .month,
            for: selectedMonth
        ) ?? DateInterval(
            start: selectedMonth,
            duration: 86400
        )
    }

    // MARK: - Week Interval

    private var weekInterval: DateInterval {
        cal.dateInterval(
            of: .weekOfYear,
            for: selectedDay
        ) ?? DateInterval(
            start: selectedDay,
            duration: 86400
        )
    }

    // MARK: - Weekly Data

    private var weekData: [DayPoint] {
        let start = weekInterval.start

        return (0..<7).compactMap { offset in

            guard let date = cal.date(
                byAdding: .day,
                value: offset,
                to: start
            ) else {
                return nil
            }

            return DayPoint(
                date: date,
                seconds: store.seconds(on: date)
            )
        }
    }

    // MARK: - Recent History

    private var recentDays: [DayPoint] {
        (0..<3).compactMap { offset in

            guard let date = cal.date(
                byAdding: .day,
                value: -offset,
                to: Date()
            ) else {
                return nil
            }

            return DayPoint(
                date: date,
                seconds: store.seconds(on: date)
            )
        }
    }

    // MARK: - Main View

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 22
            ) {

                // MARK: - Summary

                HStack(spacing: 0) {

                    summary(
                        duration(
                            store.seconds(on: Date())
                        ),
                        "Today's Focus"
                    )

                    Divider()
                        .frame(height: 46)

                    summary(
                        duration(
                            store.seconds(
                                in: cal.dateInterval(
                                    of: .weekOfYear,
                                    for: Date()
                                ) ?? weekInterval
                            )
                        ),
                        "This Week"
                    )

                    Divider()
                        .frame(height: 46)

                    summary(
                        duration(
                            store.seconds(
                                in: cal.dateInterval(
                                    of: .month,
                                    for: Date()
                                ) ?? monthInterval
                            )
                        ),
                        "This Month"
                    )
                }
                .padding(22)
                .background(
                    Palette.card,
                    in: RoundedRectangle(
                        cornerRadius: 16
                    )
                )

                // MARK: - Calendar & Chart

                HStack(
                    alignment: .top,
                    spacing: 20
                ) {

                    // MARK: - Calendar Heatmap

                    VStack(
                        alignment: .leading,
                        spacing: 20
                    ) {

                        HStack {

                            Button {
                                shiftMonth(-1)
                            } label: {
                                Image(
                                    systemName: "chevron.left"
                                )
                            }
                            .buttonStyle(.plain)

                            Text(
                                selectedMonth,
                                format: .dateTime
                                    .month(.wide)
                                    .year()
                            )
                            .font(.title3.bold())

                            Button {
                                shiftMonth(1)
                            } label: {
                                Image(
                                    systemName: "chevron.right"
                                )
                            }
                            .buttonStyle(.plain)

                            Spacer()
                        }

                        calendarGrid

                        // MARK: - Heatmap Legend

                        HStack(spacing: 6) {

                            Text("Less")
                                .foregroundStyle(
                                    .secondary
                                )

                            ForEach(0..<5, id: \.self) { level in

                                RoundedRectangle(
                                    cornerRadius: 4
                                )
                                .fill(
                                    heatColor(level)
                                )
                                .frame(
                                    width: 22,
                                    height: 13
                                )
                            }

                            Text("More")
                                .foregroundStyle(
                                    .secondary
                                )
                        }
                        .font(.caption)

                    }
                    .padding(22)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .topLeading
                    )
                    .background(
                        Palette.card,
                        in: RoundedRectangle(
                            cornerRadius: 16
                        )
                    )

                    // MARK: - Weekly Chart

                    VStack(
                        alignment: .leading,
                        spacing: 14
                    ) {

                        Text("This Week")
                            .font(.title3.bold())

                        Text(
                            "Total: \(duration(store.seconds(in: weekInterval)))"
                        )
                        .font(.caption)
                        .foregroundStyle(
                            .secondary
                        )

                        Chart(weekData) { point in

                            BarMark(
                                x: .value(
                                    "Day",
                                    point.date,
                                    unit: .day
                                ),
                                y: .value(
                                    "Hours",
                                    Double(
                                        point.seconds
                                    ) / 3600.0
                                )
                            )
                            .foregroundStyle(
                                Palette.green.gradient
                            )
                            .cornerRadius(5)
                        }
                        .chartYAxis {
                            AxisMarks(
                                position: .leading
                            )
                        }
                        .chartYScale(
                            domain: 0...max(
                                1.0,
                                (
                                    weekData.map {
                                        Double(
                                            $0.seconds
                                        ) / 3600.0
                                    }.max() ?? 1.0
                                ) * 1.2
                            )
                        )
                        .frame(height: 238)

                        Text(
                            "Select a calendar day to view its week"
                        )
                        .font(.caption2)
                        .foregroundStyle(
                            .tertiary
                        )

                    }
                    .padding(22)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .topLeading
                    )
                    .background(
                        Palette.card,
                        in: RoundedRectangle(
                            cornerRadius: 16
                        )
                    )

                }

                // MARK: - Recent History

                VStack(
                    alignment: .leading,
                    spacing: 12
                ) {

                    HStack {

                        Text("Recent History")
                            .font(.title3.bold())

                        Spacer()

                        Text("Daily focus totals")
                            .font(.caption)
                            .foregroundStyle(
                                .secondary
                            )
                    }

                    ForEach(recentDays) { point in

                        Divider()

                        HStack {

                            Text(
                                point.date,
                                format: .dateTime
                                    .month(.abbreviated)
                                    .day()
                                    .weekday(.abbreviated)
                            )

                            Spacer()

                            // 每天累積的專注時間
                            Text(
                                duration(
                                    point.seconds
                                )
                            )
                            .fontWeight(
                                .semibold
                            )
                            .monospacedDigit()
                            .frame(
                                width: 100,
                                alignment: .trailing
                            )
                        }
                        .padding(
                            .vertical,
                            3
                        )
                    }

                }
                .padding(22)
                .background(
                    Palette.card,
                    in: RoundedRectangle(
                        cornerRadius: 16
                    )
                )

            }
            .padding(30)
        }
    }

    // MARK: - Calendar Grid

    private var calendarGrid: some View {

        let first = monthInterval.start

        // Monday-first
        let weekdayOffset = (
            cal.component(
                .weekday,
                from: first
            ) + 5
        ) % 7

        let days = cal.range(
            of: .day,
            in: .month,
            for: first
        )?.count ?? 30

        return LazyVGrid(
            columns: columns,
            spacing: 7
        ) {

            // Weekday Headers

            ForEach(
                0..<7,
                id: \.self
            ) { index in

                Text(
                    ["M", "T", "W", "T", "F", "S", "S"][index]
                )
                .font(.caption)
                .foregroundStyle(
                    .secondary
                )
                .frame(
                    maxWidth: .infinity
                )
            }

            // Calendar Days

            ForEach(
                0..<(weekdayOffset + days),
                id: \.self
            ) { index in

                if index < weekdayOffset {

                    Color.clear
                        .frame(height: 39)

                } else {

                    let day = index - weekdayOffset + 1

                    let date = cal.date(
                        byAdding: .day,
                        value: day - 1,
                        to: first
                    ) ?? first

                    let focusSeconds = store.seconds(
                        on: date
                    )

                    let level = heatLevel(
                        focusSeconds
                    )

                    let isSelected = cal.isDate(
                        date,
                        inSameDayAs: selectedDay
                    )

                    Button {

                        selectedDay = date

                    } label: {

                        Text("\(day)")
                            .font(
                                .system(
                                    size: 13,
                                    weight: isSelected
                                        ? .bold
                                        : .regular
                                )
                            )
                            .foregroundStyle(
                                level >= 3
                                    ? Color.white
                                    : Color.primary
                            )
                            .frame(
                                maxWidth: .infinity
                            )
                            .frame(height: 39)
                            .background(
                                heatColor(level),
                                in: RoundedRectangle(
                                    cornerRadius: 8
                                )
                            )
                            .overlay(
                                RoundedRectangle(
                                    cornerRadius: 8
                                )
                                .stroke(
                                    isSelected
                                        ? Palette.darkGreen
                                        : Color.clear,
                                    lineWidth: 2
                                )
                            )
                    }
                    .buttonStyle(.plain)
                    .help(
                        "\(duration(focusSeconds)) focused"
                    )
                }
            }
        }
    }

    // MARK: - Change Month

    private func shiftMonth(_ amount: Int) {

        guard let next = cal.date(
            byAdding: .month,
            value: amount,
            to: selectedMonth
        ) else {
            return
        }

        selectedMonth = next
        selectedDay = next
    }

    // MARK: - Summary Component

    private func summary(
        _ value: String,
        _ label: String
    ) -> some View {

        VStack(spacing: 5) {

            Text(value)
                .font(.title.bold())
                .monospacedDigit()

            Text(label)
                .font(.caption)
                .foregroundStyle(
                    .secondary
                )
        }
        .frame(
            maxWidth: .infinity
        )
    }

    // MARK: - Heatmap Level

    private func heatLevel(
        _ seconds: Int
    ) -> Int {

        if seconds == 0 {
            return 0
        }

        if seconds < 3600 {
            return 1
        }

        if seconds < 7200 {
            return 2
        }

        if seconds < 14400 {
            return 3
        }

        return 4
    }

    // MARK: - Heatmap Color

    private func heatColor(
        _ level: Int
    ) -> Color {

        switch level {

        case 1:
            return Palette.green.opacity(0.16)

        case 2:
            return Palette.green.opacity(0.32)

        case 3:
            return Palette.green.opacity(0.63)

        case 4:
            return Palette.darkGreen

        default:
            return Color.gray.opacity(0.07)
        }
    }
}
