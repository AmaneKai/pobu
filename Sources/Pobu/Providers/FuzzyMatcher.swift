/// Scores case-insensitive in-order subsequence matches between a query and candidate string.
enum FuzzyMatcher {
    private static let baseMatchScore = 1
    private static let startOfNameBonus = 40
    private static let prefixBonus = 15
    private static let wordStartBonus = 20
    private static let consecutiveBonus = 15
    private static let exactMatchBonus = 10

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
        let negInf = Int.min / 4

        // dp[j] = best score matching queryChars[0...i] with queryChars[i] aligned at candidateChars[j].
        var prev = Array(repeating: negInf, count: n)
        for j in 0..<n where candidateChars[j] == queryChars[0] {
            var s = baseMatchScore
            if j == 0 {
                s += startOfNameBonus + prefixBonus
            } else if wordStarts[j] {
                s += wordStartBonus
            }
            prev[j] = s
        }

        if m > 1 {
            for i in 1..<m {
                var curr = Array(repeating: negInf, count: n)
                var bestNonConsecutive = negInf
                for j in i..<n {
                    // Best previous match strictly before j - 1.
                    if j >= 2 {
                        bestNonConsecutive = max(bestNonConsecutive, prev[j - 2])
                    }
                    guard candidateChars[j] == queryChars[i] else { continue }

                    var charBonus = baseMatchScore
                    if wordStarts[j] {
                        charBonus += wordStartBonus
                    }

                    // Option 1: consecutive match (prev[j - 1]).
                    var best = negInf
                    if prev[j - 1] > negInf {
                        var consec = prev[j - 1] + charBonus + consecutiveBonus
                        if j == i {
                            // Still an unbroken prefix starting at index 0.
                            consec += prefixBonus
                        }
                        best = max(best, consec)
                    }

                    // Option 2: non-consecutive match (best among 0...(j - 2)).
                    if bestNonConsecutive > negInf {
                        best = max(best, bestNonConsecutive + charBonus)
                    }

                    curr[j] = best
                }
                prev = curr
            }
        }

        guard let bestScore = prev.max(), bestScore > negInf else {
            return nil
        }

        return m == n ? bestScore + exactMatchBonus : bestScore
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
