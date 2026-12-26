import Foundation

enum CalcError: Error { case invalid, zero }
struct Parser {
    let chars: [Character]
    var i = 0
    init(_ text: String) { chars = Array(text) }
    mutating func take(_ c: Character) -> Bool {
        guard i < chars.count, chars[i] == c else { return false }
        i += 1; return true
    }
    mutating func expression() throws -> Decimal {
        var value = try product()
        while i < chars.count {
            let sign = chars[i]
            guard sign == "+" || sign == "−" else { break }
            i += 1
            let start = i
            var rhs = try product()
            if chars[i-1] == "%" && !chars[start..<i].contains(where: { "×÷".contains($0) }) { rhs *= value }
            if sign == "+" { value += rhs } else { value -= rhs }
        }
        return value
    }
    mutating func product() throws -> Decimal {
        var value = try factor()
        while i < chars.count {
            if take("×") { value *= try factor() }
            else if take("÷") {
                let rhs = try factor()
                if rhs == 0 { throw CalcError.zero }
                value /= rhs
            } else { break }
        }
        return value
    }
    mutating func factor() throws -> Decimal {
        let negative = take("−")
        var value: Decimal
        if take("(") {
            value = try expression()
            guard take(")") else { throw CalcError.invalid }
        } else {
            let start = i
            while i < chars.count && (chars[i].isNumber || chars[i] == ".") { i += 1 }
            guard i > start, let n = Decimal(string: String(chars[start..<i]), locale: Locale(identifier: "en_US_POSIX")) else { throw CalcError.invalid }
            value = n
        }
        if take("%") { value /= 100 }
        return negative ? -value : value
    }
    mutating func result() throws -> String {
        var n = try expression()
        guard i == chars.count, !n.isNaN else { throw CalcError.invalid }
        var rounded = Decimal()
        NSDecimalRound(&rounded, &n, 14, .plain)
        if rounded == 0 && n != 0 { rounded = n }
        return NSDecimalNumber(decimal: rounded).stringValue.replacingOccurrences(of: "-", with: "−")
    }
}
struct Calculator {
    var text = ""
    var previous = ""
    var error = ""
    let ops = "+−×÷"
    var balance: Int { text.reduce(0) { $0 + ($1 == "(" ? 1 : ($1 == ")" ? -1 : 0)) } }
    var preview: String {
        if !error.isEmpty { return error }
        if !previous.isEmpty || text.isEmpty { return text.isEmpty ? "0" : text }
        var parser = Parser(text + String(repeating: ")", count: balance))
        return (try? parser.result()) ?? "…"
    }
    mutating func press(_ key: String) {
        error = ""
        if key == "AC" { self = Calculator(); return }
        if !previous.isEmpty {
            if key == "=" { return }
            if key.first?.isNumber == true || key == "." || key == "()" { text = "" }
            previous = ""
        }
        if key == "del" { if !text.isEmpty { text.removeLast() }; return }
        let last = text.last ?? " "
        let end = last.isNumber || last == ")" || last == "%" || last == "."
        if key == "=" {
            if text.isEmpty { return }
            let full = text + String(repeating: ")", count: balance)
            var parser = Parser(full)
            do { let answer = try parser.result(); previous = full; text = answer }
            catch CalcError.zero { self.error = "Деление на ноль" }
            catch { self.error = "Проверьте выражение" }
            return
        }
        if text.count >= 180 { return }
        if key == "()" {
            if end && balance > 0 { text += ")" }
            else { text += end ? "×(" : "(" }
        } else if key == "%" {
            if end && last != "%" { text += key }
        } else if ops.contains(key) {
            if end { text += key }
            else if key == "−" && (text.isEmpty || "(×÷".contains(last)) { text += key }
            else if ops.contains(last), let before = text.dropLast().last, !ops.contains(before), before != "(" { text.removeLast(); text += key }
        } else {
            if last == ")" || last == "%" { text += "×" }
            let part = text.reversed().prefix { $0.isNumber || $0 == "." }
            if key == "." {
                if !part.contains(".") { text += part.isEmpty ? "0." : "." }
            } else if part.count < 30 {
                if part.count == 1 && part.first == "0" { text.removeLast() }
                text += key
            }
        }
    }
}

