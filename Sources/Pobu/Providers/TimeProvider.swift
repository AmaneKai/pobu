import AppKit
import os

/// Shows the time somewhere else next to the local time. Enter copies the other place's time.
struct TimeProvider: AnswerProvider {
    private static let timeFormatter = OSAllocatedUnfairLock(
        initialState: {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            formatter.dateStyle = .none
            return formatter
        }())
    private static let patternFormatter = OSAllocatedUnfairLock(initialState: DateFormatter())

    private let now: @Sendable () -> Date
    private let localZone: @Sendable () -> TimeZone
    private let locale: Locale
    private let copy: @MainActor @Sendable (String) -> Void

    init(
        now: @escaping @Sendable () -> Date = { Date() },
        localZone: @escaping @Sendable () -> TimeZone = { .autoupdatingCurrent },
        locale: Locale = .autoupdatingCurrent,
        copy: @escaping @MainActor @Sendable (String) -> Void = { text in
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        }
    ) {
        self.now = now
        self.localZone = localZone
        self.locale = locale
        self.copy = copy
    }

    func answer(for query: String) -> [SearchResult]? {
        guard let place = TimeParser.parse(query), let zone = place.timeZone else { return nil }
        let date = now()
        let local = localZone()

        let there = time(date, in: zone)
        let differentDay = format(date, "yyyy-MM-dd", zone) != format(date, "yyyy-MM-dd", local)
        let shown = differentDay ? "\(format(date, "EEE", zone)) \(there)" : there
        let offset = Self.offset(zone.secondsFromGMT(for: date) - local.secondsFromGMT(for: date))
        let copy = self.copy
        return [
            SearchResult(
                id: "time",
                title: shown,
                icon: .symbol("clock"),
                copyText: there,
                card: SearchResult.Card(
                    label: "Time",
                    input: time(date, in: local),
                    inputCaption: "Local",
                    answerCaption: "\(place.city) · \(offset)"
                ),
                action: { copy(there) }
            )
        ]
    }

    /// Writes a difference in seconds as `+1 h`, `-8 h` or `+5:30 h`.
    static func offset(_ seconds: Int) -> String {
        let minutes = abs(seconds) / 60
        let sign = seconds < 0 ? "-" : "+"
        let rest = minutes % 60 == 0 ? "" : String(format: ":%02d", minutes % 60)
        return "\(sign)\(minutes / 60)\(rest) h"
    }

    /// The short time style follows the Mac's 12 or 24-hour setting.
    private func time(_ date: Date, in zone: TimeZone) -> String {
        Self.timeFormatter.withLock { formatter in
            formatter.locale = locale
            formatter.timeZone = zone
            return formatter.string(from: date)
        }
    }

    private func format(_ date: Date, _ pattern: String, _ zone: TimeZone) -> String {
        Self.patternFormatter.withLock { formatter in
            formatter.locale = locale
            formatter.timeZone = zone
            formatter.dateFormat = pattern
            return formatter.string(from: date)
        }
    }
}
