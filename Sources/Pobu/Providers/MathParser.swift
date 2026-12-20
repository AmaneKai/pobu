import Foundation

/// Evaluates arithmetic expressions with a recursive descent parser.
///
/// Grammar, lowest to highest precedence:
///
///     expression := term (("+" | "-") term)*
///     term       := unary (("*" | "/" | "%") unary)*
///     unary      := ("-" | "+") unary | power
///     power      := atom ("^" unary)?
///     atom       := number | constant | function "(" expression ")" | "(" expression ")"
///
/// `power` sits below `unary`, so `-2^2` is `-4`. Its exponent is a `unary`, so `^` groups from
/// the right (`2^3^2` is `512`) and `2^-1` works.
enum MathParser {
    struct Evaluation: Equatable {
        let value: Double
        /// True when the input is a single number or constant, such as `42` or `pi`.
        let isLiteral: Bool
    }

    /// Returns `nil` for incomplete or invalid input, and for results that are not finite.
    static func evaluate(_ input: String) -> Evaluation? {
        guard let tokens = tokenize(input), !tokens.isEmpty else { return nil }
        var parser = Parser(tokens: tokens)
        guard let value = parser.parseExpression(), parser.isAtEnd, value.isFinite else {
            return nil
        }
        return Evaluation(value: value, isLiteral: tokens.count == 1)
    }

    /// Formats with at most 10 significant digits and no trailing zeros.
    static func format(_ value: Double) -> String {
        guard value != 0 else { return "0" }
        let magnitude = abs(value)
        if magnitude >= 1e10 && magnitude < 1e15 {
            let scale = pow(10, floor(log10(magnitude)) - 9)
            return String(format: "%.0f", (value / scale).rounded() * scale)
        }
        return String(format: "%.10g", value)
    }

    // MARK: - Tokens

    fileprivate enum Token: Equatable {
        case number(Double)
        case name(String)
        case plus, minus, star, slash, percent, caret
        case open, close
    }

    private static func tokenize(_ input: String) -> [Token]? {
        let chars = Array(input)
        var tokens: [Token] = []
        var index = 0

        while index < chars.count {
            let ch = chars[index]
            switch ch {
            case " ", "\t", ",":
                index += 1
            case "+":
                tokens.append(.plus)
                index += 1
            case "-":
                tokens.append(.minus)
                index += 1
            case "*", "×":
                tokens.append(.star)
                index += 1
            case "/":
                tokens.append(.slash)
                index += 1
            case "%":
                tokens.append(.percent)
                index += 1
            case "^":
                tokens.append(.caret)
                index += 1
            case "(":
                tokens.append(.open)
                index += 1
            case ")":
                tokens.append(.close)
                index += 1
            default:
                if ch.isASCII && (ch.isNumber || ch == ".") {
                    var text = ""
                    while index < chars.count {
                        let c = chars[index]
                        if c == "," {
                            index += 1
                        } else if c.isASCII && (c.isNumber || c == ".") {
                            text.append(c)
                            index += 1
                        } else {
                            break
                        }
                    }
                    guard let number = Double(text) else { return nil }
                    tokens.append(.number(number))
                } else if ch.isLetter {
                    var text = ""
                    while index < chars.count, chars[index].isLetter {
                        text.append(chars[index])
                        index += 1
                    }
                    let word = text.lowercased()
                    tokens.append(word == "x" ? .star : .name(word))
                } else {
                    return nil
                }
            }
        }
        return tokens
    }

    // MARK: - Parser

    private struct Parser {
        let tokens: [Token]
        var position = 0

        init(tokens: [Token]) {
            self.tokens = tokens
        }

        var isAtEnd: Bool { position >= tokens.count }

        private var current: Token? { isAtEnd ? nil : tokens[position] }

        private mutating func advance() { position += 1 }

        private mutating func accept(_ token: Token) -> Bool {
            guard current == token else { return false }
            advance()
            return true
        }

        mutating func parseExpression() -> Double? {
            guard var left = parseTerm() else { return nil }
            while let token = current, token == .plus || token == .minus {
                advance()
                guard let right = parseTerm() else { return nil }
                left = token == .plus ? left + right : left - right
            }
            return left
        }

        private mutating func parseTerm() -> Double? {
            guard var left = parseUnary() else { return nil }
            while let token = current, token == .star || token == .slash || token == .percent {
                advance()
                guard let right = parseUnary() else { return nil }
                switch token {
                case .star: left *= right
                case .slash: left /= right
                default: left = left.truncatingRemainder(dividingBy: right)
                }
            }
            return left
        }

        private mutating func parseUnary() -> Double? {
            if accept(.minus) {
                return parseUnary().map { -$0 }
            }
            if accept(.plus) {
                return parseUnary()
            }
            return parsePower()
        }

        private mutating func parsePower() -> Double? {
            guard let base = parseAtom() else { return nil }
            if accept(.caret) {
                guard let exponent = parseUnary() else { return nil }
                return pow(base, exponent)
            }
            return base
        }

        private mutating func parseAtom() -> Double? {
            guard let token = current else { return nil }
            switch token {
            case .number(let value):
                advance()
                return value
            case .open:
                advance()
                guard let value = parseExpression(), accept(.close) else { return nil }
                return value
            case .name(let name):
                advance()
                if let constant = MathParser.constants[name] {
                    return constant
                }
                guard let function = MathParser.functions[name], accept(.open),
                    let argument = parseExpression(), accept(.close)
                else { return nil }
                return function(argument)
            default:
                return nil
            }
        }
    }

    private static let constants: [String: Double] = [
        "pi": Double.pi,
        "e": M_E,
    ]

    private static let functions: [String: @Sendable (Double) -> Double] = [
        "sqrt": { $0.squareRoot() },
        "abs": { abs($0) },
        "round": { $0.rounded() },
        "floor": { $0.rounded(.down) },
        "ceil": { $0.rounded(.up) },
        "sin": { sin($0) },
        "cos": { cos($0) },
        "tan": { tan($0) },
        "log": { log10($0) },
        "ln": { log($0) },
    ]
}
