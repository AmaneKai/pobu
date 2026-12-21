import Foundation
import os

/// Keeps exchange rates in memory and on disk, and fetches new ones about once a day.
final class RateStore: Sendable {
    struct Snapshot: Codable, Equatable, Sendable {
        var source = "Frankfurter"
        let fetchedAt: Date
        /// Units of each currency per euro.
        let rates: [String: Double]
    }

    private struct Row: Decodable {
        let base: String
        let quote: String
        let rate: Double
    }

    static let shared = RateStore(
        fileURL: FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Pobu/rates.json"))

    private static let endpoint = URL(string: "https://api.frankfurter.dev/v2/rates?base=eur")!

    private let fileURL: URL
    private let fetch: @Sendable () async throws -> Data
    private let now: @Sendable () -> Date
    private let stored: OSAllocatedUnfairLock<Snapshot?>

    init(
        fileURL: URL,
        fetch: @escaping @Sendable () async throws -> Data = { try await RateStore.download() },
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.fileURL = fileURL
        self.fetch = fetch
        self.now = now
        let saved = (try? Data(contentsOf: fileURL))
            .flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        self.stored = OSAllocatedUnfairLock(initialState: saved)
    }

    var snapshot: Snapshot? { stored.withLock { $0 } }

    /// Fetches when the saved rates are too old. A failure keeps the old rates.
    func refreshIfStale(everyHours hours: Int = 24) async {
        let maxAge = TimeInterval(hours * 60 * 60)
        if let snapshot, now().timeIntervalSince(snapshot.fetchedAt) < maxAge { return }
        let data: Data
        do {
            data = try await fetch()
        } catch {
            Log.write("exchange rates: fetch failed (\(error.localizedDescription))")
            return
        }
        guard let rows = try? JSONDecoder().decode([Row].self, from: data) else {
            Log.write("exchange rates: the reply was not in the expected shape")
            return
        }

        var rates: [String: Double] = [:]
        for row in rows where row.base == "EUR" && row.rate > 0 {
            rates[row.quote] = row.rate
        }
        guard !rates.isEmpty else {
            Log.write("exchange rates: the reply had no euro rates")
            return
        }
        rates["EUR"] = 1

        let fresh = Snapshot(fetchedAt: now(), rates: rates)
        stored.withLock { $0 = fresh }
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(fresh).write(to: fileURL, options: .atomic)
        } catch {
            Log.write("exchange rates: could not save (\(error.localizedDescription))")
        }
    }

    /// Checks every hour, so a failed fetch is retried and a sleeping Mac catches up.
    func startRefreshing(everyHours hours: Int) -> Task<Void, Never> {
        Task.detached(priority: .utility) {
            while !Task.isCancelled {
                await self.refreshIfStale(everyHours: hours)
                try? await Task.sleep(for: .seconds(60 * 60))
            }
        }
    }

    private static func download() async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: endpoint)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
