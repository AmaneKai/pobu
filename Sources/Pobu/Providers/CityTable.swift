import Foundation

/// A place the time card can show: the city to display and its `TimeZone` identifier.
struct Place: Sendable, Equatable {
    let city: String
    let identifier: String

    var timeZone: TimeZone? { TimeZone(identifier: identifier) }
}

/// Maps city and country names to time zones. Offsets are never stored; `TimeZone` works them
/// out, including daylight saving.
enum CityTable {
    /// Looks up a name. Case and extra spaces don't matter.
    static func place(named name: String) -> Place? {
        let key = name.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return places[key]
    }

    /// All names in the table, for tests.
    static var allNames: [String] { Array(places.keys) }

    private static let places: [String: Place] = {
        var table: [String: Place] = [:]
        for (names, city, identifier) in entries {
            let place = Place(city: city, identifier: identifier)
            for name in names {
                table[name] = place
            }
        }
        return table
    }()

    // A city shows its own name. A country with several zones uses its capital, except the USA,
    // which uses New York.
    private static let entries: [(names: [String], city: String, identifier: String)] = [
        (["tokyo", "japan"], "Tokyo", "Asia/Tokyo"),
        (["osaka"], "Osaka", "Asia/Tokyo"),
        (["paris", "france"], "Paris", "Europe/Paris"),
        (
            ["london", "uk", "united kingdom", "england", "britain", "great britain"], "London",
            "Europe/London"
        ),
        (
            ["new york", "nyc", "usa", "us", "united states", "america"], "New York",
            "America/New_York"
        ),
        (["los angeles"], "Los Angeles", "America/Los_Angeles"),
        (["san francisco"], "San Francisco", "America/Los_Angeles"),
        (["seattle"], "Seattle", "America/Los_Angeles"),
        (["chicago"], "Chicago", "America/Chicago"),
        (["denver"], "Denver", "America/Denver"),
        (["honolulu", "hawaii"], "Honolulu", "Pacific/Honolulu"),
        (["anchorage", "alaska"], "Anchorage", "America/Anchorage"),
        (["toronto"], "Toronto", "America/Toronto"),
        (["ottawa", "canada"], "Ottawa", "America/Toronto"),
        (["vancouver"], "Vancouver", "America/Vancouver"),
        (["mexico city", "mexico"], "Mexico City", "America/Mexico_City"),
        (["sao paulo"], "Sao Paulo", "America/Sao_Paulo"),
        (["brasilia", "brazil", "brasil"], "Brasilia", "America/Sao_Paulo"),
        (["buenos aires", "argentina"], "Buenos Aires", "America/Argentina/Buenos_Aires"),
        (["berlin", "germany"], "Berlin", "Europe/Berlin"),
        (["madrid", "spain"], "Madrid", "Europe/Madrid"),
        (["rome", "italy"], "Rome", "Europe/Rome"),
        (["amsterdam", "netherlands"], "Amsterdam", "Europe/Amsterdam"),
        (["moscow", "russia"], "Moscow", "Europe/Moscow"),
        (["istanbul", "turkey"], "Istanbul", "Europe/Istanbul"),
        (["dubai"], "Dubai", "Asia/Dubai"),
        (["abu dhabi", "uae", "united arab emirates"], "Abu Dhabi", "Asia/Dubai"),
        (["new delhi", "india"], "New Delhi", "Asia/Kolkata"),
        (["delhi"], "Delhi", "Asia/Kolkata"),
        (["mumbai"], "Mumbai", "Asia/Kolkata"),
        (["kolkata"], "Kolkata", "Asia/Kolkata"),
        (["bangkok", "thailand"], "Bangkok", "Asia/Bangkok"),
        (["singapore"], "Singapore", "Asia/Singapore"),
        (["hong kong"], "Hong Kong", "Asia/Hong_Kong"),
        (["beijing", "china"], "Beijing", "Asia/Shanghai"),
        (["shanghai"], "Shanghai", "Asia/Shanghai"),
        (["seoul", "korea", "south korea"], "Seoul", "Asia/Seoul"),
        (["taipei", "taiwan"], "Taipei", "Asia/Taipei"),
        (["manila", "philippines"], "Manila", "Asia/Manila"),
        (["jakarta", "indonesia"], "Jakarta", "Asia/Jakarta"),
        (["sydney"], "Sydney", "Australia/Sydney"),
        (["melbourne"], "Melbourne", "Australia/Melbourne"),
        (["canberra", "australia"], "Canberra", "Australia/Sydney"),
        (["auckland"], "Auckland", "Pacific/Auckland"),
        (["wellington", "new zealand"], "Wellington", "Pacific/Auckland"),
        (["cairo", "egypt"], "Cairo", "Africa/Cairo"),
        (["lagos"], "Lagos", "Africa/Lagos"),
        (["abuja", "nigeria"], "Abuja", "Africa/Lagos"),
        (["nairobi", "kenya"], "Nairobi", "Africa/Nairobi"),
        (["johannesburg"], "Johannesburg", "Africa/Johannesburg"),
        (["pretoria", "south africa"], "Pretoria", "Africa/Johannesburg"),
    ]
}
