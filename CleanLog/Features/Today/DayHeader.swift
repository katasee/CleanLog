import Foundation

struct DayHeader: Equatable {
    let title: String
    let subtitle: String
    let isToday: Bool
}

extension DayHeader {
    init(day: DayKey, kind: DayKind, calendar: Calendar, locale: Locale) {
        switch kind {
        case .today:
            self.init(
                title: String(localized: .todayHeaderTitle, locale: locale),
                subtitle: DayFormat.weekdayAndDate(day, calendar: calendar, locale: locale),
                isToday: true
            )
        case .past, .future:
            self.init(
                title: DayFormat.dayAndMonth(day, calendar: calendar, locale: locale),
                subtitle: DayFormat.weekday(day, calendar: calendar, locale: locale),
                isToday: false
            )
        }
    }
}
