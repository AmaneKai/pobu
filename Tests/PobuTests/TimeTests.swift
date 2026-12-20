import AppKit
import Testing

@testable import PobuCore

/// Noon UTC on the given day.
private func noon(_ month: Int, _ day: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
}

private func answer(_ query: String, on date: Date, from zone: String) -> SearchResult? {
    let local = TimeZone(identifier: zone)!
    let provider = TimeProvider(
        now: { date }, localZone: { local }, locale: Locale(identifier: "en_GB"))
    return provider.answer(for: query)?.first
}

@Test func everyPlaceNameResolves() {
    #expect(CityTable.allNames.count >= 50)
    for name in CityTable.allNames {
        #expect(CityTable.place(named: name)?.timeZone != nil, "\(name)")
    }
}

@Test func parserReadsPhrasesAndIgnoresOtherText() {
    #expect(TimeParser.parse("time in tokyo")?.city == "Tokyo")
    #expect(TimeParser.parse("  Japan   LOCAL time ")?.city == "Tokyo")
    #expect(TimeParser.parse("seattle time")?.city == "Seattle")
    #expect(TimeParser.parse("time machine") == nil)
    #expect(TimeParser.parse("time in narnia") == nil)
    #expect(TimeParser.parse("tokyo") == nil)
}

@Test func offsetFollowsDaylightSaving() {
    let winter = answer("time in paris", on: noon(1, 15), from: "UTC")
    let summer = answer("time in paris", on: noon(7, 15), from: "UTC")

    #expect(winter?.card?.answerCaption == "Paris · +1 h")
    #expect(winter?.title == "13:00")
    #expect(summer?.card?.answerCaption == "Paris · +2 h")
    #expect(summer?.title == "14:00")
}

@Test func showsWeekdayWhenTheDateDiffersButCopiesOnlyTheTime() {
    let result = answer("tokyo time", on: noon(1, 15).addingTimeInterval(8 * 3600), from: "UTC")

    #expect(result?.title == "Fri 05:00")
    #expect(result?.copyText == "05:00")
    #expect(result?.card?.input == "20:00")
}

@Test func halfHourOffsets() {
    let result = answer("time in india", on: noon(1, 15), from: "UTC")

    #expect(result?.card?.answerCaption == "New Delhi · +5:30 h")
    #expect(TimeProvider.offset(-8 * 3600) == "-8 h")
}
