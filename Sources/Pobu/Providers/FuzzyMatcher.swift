/// Scores case-insensitive in-order subsequence matches between a query and candidate string.
enum FuzzyMatcher {
    private static let baseMatchScore = 1
    private static let startOfNameBonus = 40
    private static let prefixBonus = 15
    private static let wordStartBonus = 20
    private static let consecutiveBonus = 15
    private static let exactMatchBonus = 10
    private static let unreachable = Int.min / 4

    /// Returns a score if all characters of `query` appear in order in `candidate`
    /// (case-insensitive), or `nil` if they do not match. Higher scores rank better.
    static func score(query: String, candidate: String) -> Int? {
        let queryChars = Array(query.lowercased())
        let originalCandidate = Array(candidate)
        let candidateChars = Array(candidate.lowercased())

        let m = queryChars.count
        let n = candidateChars.count
        guard m > 0, m <= n else { return nil }

        // Fast subsequence rejection before allocating DP state.
        var scanIndex = 0
        for ch in candidateChars where ch == queryChars[scanIndex] {
            scanIndex += 1
            if scanIndex == m { break }
        }
        guard scanIndex == m else { return nil }

        let wordStarts = computeWordStarts(for: originalCandidate)

        // row[j] = best score with the latest query character aligned at candidateChars[j].
        var row = firstRow(for: queryChars[0], in: candidateChars, wordStarts: wordStarts)
        for i in 1..<m {
            row = nextRow(
                after: row, for: queryChars[i], at: i, in: candidateChars, wordStarts: wordStarts)
        }

        guard let bestScore = row.max(), bestScore > unreachable else { return nil }
        return m == n ? bestScore + exactMatchBonus : bestScore
    }

    private static func firstRow(
        for wanted: Character, in candidate: [Character], wordStarts: [Bool]
    ) -> [Int] {
        candidate.indices.map { j in
            guard candidate[j] == wanted else { return unreachable }
            if j == 0 { return baseMatchScore + startOfNameBonus + prefixBonus }
            return baseMatchScore + (wordStarts[j] ? wordStartBonus : 0)
        }
    }

    /// Scores query character `i` from the row for the character before it.
    private static func nextRow(
        after previous: [Int], for wanted: Character, at i: Int, in candidate: [Character],
        wordStarts: [Bool]
    ) -> [Int] {
        var row = Array(repeating: unreachable, count: candidate.count)
        // Best previous match strictly before j - 1.
        var bestApart = unreachable
        for j in i..<candidate.count {
            if j >= 2 {
                bestApart = max(bestApart, previous[j - 2])
            }
            guard candidate[j] == wanted else { continue }

            let bonus = baseMatchScore + (wordStarts[j] ? wordStartBonus : 0)
            if previous[j - 1] > unreachable {
                // `j == i` is still an unbroken prefix starting at index 0.
                row[j] = previous[j - 1] + bonus + consecutiveBonus + (j == i ? prefixBonus : 0)
            }
            if bestApart > unreachable {
                row[j] = max(row[j], bestApart + bonus)
            }
        }
        return row
    }

    private static func computeWordStarts(for characters: [Character]) -> [Bool] {
        var result = Array(repeating: false, count: characters.count)
        guard !characters.isEmpty else { return result }
        result[0] = true

        for index in 1..<characters.count {
            let previous = characters[index - 1]
            let current = characters[index]
            if isSeparator(previous) && !isSeparator(current) {
                result[index] = true
            } else if previous.isLowercase && current.isUppercase {
                result[index] = true
            }
        }
        return result
    }

    private static func isSeparator(_ ch: Character) -> Bool {
        ch == " " || ch == "-" || ch == "_" || ch == "." || ch == "/"
    }
}
