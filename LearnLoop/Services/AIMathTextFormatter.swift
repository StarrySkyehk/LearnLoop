import Foundation

enum AIMathTextFormatter {
    private static let superscriptMap: [Character: Character] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
        "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        "+": "⁺", "-": "⁻", "−": "⁻", "=": "⁼", "(": "⁽", ")": "⁾",
        "n": "ⁿ", "i": "ⁱ", "x": "ˣ", "y": "ʸ",
        "a": "ᵃ", "b": "ᵇ", "c": "ᶜ", "d": "ᵈ", "e": "ᵉ",
        "m": "ᵐ", "k": "ᵏ", "p": "ᵖ", "r": "ʳ", "t": "ᵗ"
    ]

    private static let subscriptMap: [Character: Character] = [
        "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
        "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉",
        "+": "₊", "-": "₋", "−": "₋", "=": "₌", "(": "₍", ")": "₎",
        "a": "ₐ", "e": "ₑ", "h": "ₕ", "i": "ᵢ", "j": "ⱼ",
        "k": "ₖ", "l": "ₗ", "m": "ₘ", "n": "ₙ", "o": "ₒ",
        "p": "ₚ", "r": "ᵣ", "s": "ₛ", "t": "ₜ", "u": "ᵤ",
        "v": "ᵥ", "x": "ₓ"
    ]

    /// Command replacements ordered longest-first so prefixes like `\le` don't break `\leq` or `\left`.
    private static let commandReplacements: [(String, String)] = [
        ("\\leftrightarrow", "⇔"),
        ("\\Leftrightarrow", "⇔"),
        ("\\rightarrow", "→"),
        ("\\Rightarrow", "⇒"),
        ("\\leftarrow", "←"),
        ("\\Leftarrow", "⇐"),
        ("\\therefore", "∴"),
        ("\\because", "∵"),
        ("\\parallel", "∥"),
        ("\\triangle", "△"),
        ("\\implies", "⇒"),
        ("\\approx", "≈"),
        ("\\degree", "°"),
        ("\\propto", "∝"),
        ("\\langle", "⟨"),
        ("\\rangle", "⟩"),
        ("\\times", "×"),
        ("\\equiv", "≡"),
        ("\\infty", "∞"),
        ("\\Delta", "Δ"),
        ("\\delta", "δ"),
        ("\\alpha", "α"),
        ("\\theta", "θ"),
        ("\\sigma", "σ"),
        ("\\gamma", "γ"),
        ("\\angle", "∠"),
        ("\\displaystyle", ""),
        ("\\qquad", "  "),
        ("\\right", ""),
        ("\\cdots", "⋯"),
        ("\\ldots", "…"),
        ("\\cdot", "·"),
        ("\\beta", "β"),
        ("\\perp", "⊥"),
        ("\\quad", " "),
        ("\\left", ""),
        ("\\circ", "°"),
        ("\\dots", "…"),
        ("\\div", "÷"),
        ("\\leq", "≤"),
        ("\\geq", "≥"),
        ("\\neq", "≠"),
        ("\\iff", "⇔"),
        ("\\sin", "sin"),
        ("\\cos", "cos"),
        ("\\tan", "tan"),
        ("\\log", "log"),
        ("\\ln", "ln"),
        ("\\lim", "lim"),
        ("\\max", "max"),
        ("\\min", "min"),
        ("\\pm", "±"),
        ("\\mp", "∓"),
        ("\\le", "≤"),
        ("\\ge", "≥"),
        ("\\ne", "≠"),
        ("\\to", "→"),
        ("\\pi", "π"),
        ("\\,", " "),
        ("\\;", " "),
        ("\\:", " "),
        ("\\!", "")
    ]

    private static let unwrapCommands: [String] = [
        "\\text", "\\textrm", "\\textit", "\\textbf",
        "\\mathrm", "\\mathbf", "\\mathit", "\\mathsf",
        "\\boxed", "\\boldsymbol", "\\operatorname"
    ]

    private static let environmentNames: [String] = [
        "aligned", "align*", "align", "cases", "array", "equation*", "equation", "gather*", "gather", "matrix", "pmatrix", "bmatrix"
    ]

    /// Converts raw LLM output containing possible LaTeX formulas into readable math text
    /// using Unicode symbols and `[[numerator|denominator]]` tokens supported by `MathExpressionView`.
    static func format(_ raw: String) -> String {
        var text = raw.replacingOccurrences(of: "\r\n", with: "\n")

        // 1. Clean LaTeX block environments (`\begin{aligned} ... \end{aligned}`, etc.)
        text = stripEnvironments(text)

        // 2. Replace display math delimiters `$$...$$` and `\[...\]`
        text = replaceBlockMath(text, open: "$$", close: "$$")
        text = replaceBlockMath(text, open: "\\[", close: "\\]")

        // 3. Replace inline math delimiters `\(...\)` and smart `$...$` (preserving prices like `$420`)
        text = replaceInlineMath(text, open: "\\(", close: "\\)")
        text = replaceSmartDollarMath(text)

        // 4. Also convert any stray LaTeX commands outside delimiters (models sometimes omit `$`)
        text = convertMathBody(text, allowStackedFractions: true)

        // 5. Collapse excessive blank lines while preserving clean paragraph breaks
        text = normalizeWhitespace(text)

        return text
    }

    // MARK: - Delimiter Stripping

    private static func stripEnvironments(_ input: String) -> String {
        var result = input
        for env in environmentNames {
            result = result.replacingOccurrences(of: "\\begin{\(env)}", with: "")
            result = result.replacingOccurrences(of: "\\end{\(env)}", with: "")
        }
        // Remove optional alignment column spec like {lcl} or {cc} if immediately after stripped array
        if let regex = try? NSRegularExpression(pattern: "\\\\begin\\{[^}]*\\}(\\{[^}]*\\})?") {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "")
        }
        if let regex = try? NSRegularExpression(pattern: "\\\\end\\{[^}]*\\}") {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "")
        }
        return result
    }

    private static func replaceBlockMath(_ input: String, open: String, close: String) -> String {
        var result = ""
        var idx = input.startIndex
        while idx < input.endIndex {
            guard let startRange = input[idx...].range(of: open) else {
                result.append(contentsOf: input[idx...])
                break
            }
            result.append(contentsOf: input[idx..<startRange.lowerBound])
            let bodyStart = startRange.upperBound
            guard let endRange = input[bodyStart...].range(of: close) else {
                // Incomplete block during streaming: convert what has arrived so far cleanly
                let partial = String(input[bodyStart...])
                result.append(convertMathBody(partial, allowStackedFractions: true))
                break
            }
            let body = String(input[bodyStart..<endRange.lowerBound])
            let converted = convertMathBody(body, allowStackedFractions: true)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !result.isEmpty && !result.hasSuffix("\n") {
                result.append("\n")
            }
            result.append(converted)
            idx = endRange.upperBound
            if idx < input.endIndex && !input[idx...].hasPrefix("\n") {
                result.append("\n")
            }
        }
        return result
    }

    private static func replaceInlineMath(_ input: String, open: String, close: String) -> String {
        var result = ""
        var idx = input.startIndex
        while idx < input.endIndex {
            guard let startRange = input[idx...].range(of: open) else {
                result.append(contentsOf: input[idx...])
                break
            }
            result.append(contentsOf: input[idx..<startRange.lowerBound])
            let bodyStart = startRange.upperBound
            guard let endRange = input[bodyStart...].range(of: close) else {
                let partial = String(input[bodyStart...])
                result.append(convertMathBody(partial, allowStackedFractions: true))
                break
            }
            let body = String(input[bodyStart..<endRange.lowerBound])
            result.append(convertMathBody(body, allowStackedFractions: true))
            idx = endRange.upperBound
        }
        return result
    }

    /// Strips `$...$` only when the inner text looks like a LaTeX math expression,
    /// leaving HKD/USD prices like `$420`, `$1,200`, `售价 $200，原价 $300` completely intact.
    private static func replaceSmartDollarMath(_ input: String) -> String {
        var result = ""
        var idx = input.startIndex

        while idx < input.endIndex {
            guard let dollarIdx = input[idx...].firstIndex(of: "$") else {
                result.append(contentsOf: input[idx...])
                break
            }

            // Skip escaped dollar `\$`
            if dollarIdx > input.startIndex && input[input.index(before: dollarIdx)] == "\\" {
                result.append(contentsOf: input[idx..<input.index(before: dollarIdx)])
                result.append("$")
                idx = input.index(after: dollarIdx)
                continue
            }

            result.append(contentsOf: input[idx..<dollarIdx])
            let bodyStart = input.index(after: dollarIdx)
            guard bodyStart < input.endIndex,
                  let closeIdx = input[bodyStart...].firstIndex(of: "$") else {
                result.append("$")
                idx = bodyStart
                continue
            }

            let inner = String(input[bodyStart..<closeIdx])
            if isLikelyInlineMath(inner) {
                result.append(convertMathBody(inner, allowStackedFractions: true))
                idx = input.index(after: closeIdx)
            } else {
                // Keep the opening `$` as literal currency and continue scanning from right after it
                result.append("$")
                idx = bodyStart
            }
        }
        return result
    }

    private static func isLikelyInlineMath(_ inner: String) -> Bool {
        let trimmed = inner.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty,
              !inner.contains("\n"),
              trimmed.count <= 120 else {
            return false
        }
        // Reject leading/trailing spaces inside `$ ... $` (typical of prose between two prices)
        if inner.first == " " || inner.last == " " {
            return false
        }
        // Reject currency prose containing CJK characters without a LaTeX backslash command
        let hasCJK = trimmed.unicodeScalars.contains { scalar in
            (0x4E00...0x9FFF).contains(scalar.value)
        }
        if hasCJK && !trimmed.contains("\\") {
            return false
        }
        // Reject pure currency amounts like `100` or `420.50` or `1,200`
        let numericOnly = CharacterSet(charactersIn: "0123456789.,")
        if trimmed.unicodeScalars.allSatisfy({ numericOnly.contains($0) }) {
            return false
        }
        // Accept if it contains LaTeX command, operators, scripts, or is a short variable/equation
        let mathSignals = ["\\", "^", "_", "=", "+", "−", "×", "÷", "/", "<", ">", "{", "}", "(", ")", "√", "π", "Δ", "θ"]
        if mathSignals.contains(where: { trimmed.contains($0) }) {
            return true
        }
        // Short Latin variable like `$x$`, `$y$`, `$AB$`, `$-3x$`
        let simpleVarPattern = "^[-+−]?[A-Za-z0-9]+$"
        if trimmed.range(of: simpleVarPattern, options: .regularExpression) != nil && trimmed.count <= 6 {
            return true
        }
        return false
    }

    // MARK: - Math Body Conversion

    private static func convertMathBody(_ input: String, allowStackedFractions: Bool) -> String {
        var text = input

        // Convert LaTeX line breaks (`\\`) and alignment markers (`&=`, `&`)
        text = text.replacingOccurrences(of: "\\\\", with: "\n")
        text = text.replacingOccurrences(of: "&=", with: "=")
        text = text.replacingOccurrences(of: " & ", with: " ")

        // Remove `\displaystyle` first so following commands match cleanly
        for cmd in unwrapCommands {
            text = replaceUnaryCommand(text, command: cmd) { inner in
                convertMathBody(inner, allowStackedFractions: allowStackedFractions)
            }
        }

        // Convert overline / bar (`\overline{x}`, `\bar{x}`)
        text = replaceUnaryCommand(text, command: "\\overline") { inner in
            applyOverline(convertMathBody(inner, allowStackedFractions: false))
        }
        text = replaceUnaryCommand(text, command: "\\bar") { inner in
            applyOverline(convertMathBody(inner, allowStackedFractions: false))
        }

        // Convert `\frac`, `\dfrac`, `\tfrac` recursively (brace-balanced)
        for fracCmd in ["\\dfrac", "\\tfrac", "\\frac"] {
            text = replaceFractionCommand(text, command: fracCmd, allowStacked: allowStackedFractions)
        }

        // Convert `\sqrt[n]{x}` and `\sqrt{x}`
        text = replaceSqrtCommand(text)

        // Convert `^\circ` / `^{\circ}` directly to `°` before general superscript handling
        text = text.replacingOccurrences(of: "^{\\circ}", with: "°")
        text = text.replacingOccurrences(of: "^\\circ", with: "°")

        // Replace named LaTeX symbol commands
        for (cmd, replacement) in commandReplacements {
            text = replaceCommandToken(text, command: cmd, with: replacement)
        }

        // Convert superscripts & subscripts (`^{...}`, `^2`, `_{...}`, `_1`)
        text = convertScripts(text, marker: "^", map: superscriptMap, fallbackPrefix: "^")
        text = convertScripts(text, marker: "_", map: subscriptMap, fallbackPrefix: "_")

        // Convert remaining single-word `\<letters>` if it looks like a harmless function name,
        // or strip leftover standalone braces from LaTeX grouping
        text = cleanupLeftoverLatex(text)

        return text
    }

    private static func replaceCommandToken(_ input: String, command: String, with replacement: String) -> String {
        guard input.contains(command) else { return input }
        // Symbol commands like `\,`, `\;`, `\!`, `\:` can be replaced directly
        let lastChar = command.last
        let isWordCommand = lastChar.map { $0.isLetter } ?? false
        if !isWordCommand {
            return input.replacingOccurrences(of: command, with: replacement)
        }
        // Word command: ensure next character isn't another ASCII letter (e.g. don't turn `\le` inside `\left`)
        var result = ""
        var idx = input.startIndex
        while idx < input.endIndex {
            guard let range = input[idx...].range(of: command) else {
                result.append(contentsOf: input[idx...])
                break
            }
            result.append(contentsOf: input[idx..<range.lowerBound])
            let after = range.upperBound
            if after < input.endIndex && input[after].isLetter {
                result.append(contentsOf: input[range])
            } else {
                result.append(replacement)
            }
            idx = after
        }
        return result
    }

    private static func replaceUnaryCommand(
        _ input: String,
        command: String,
        transform: (String) -> String
    ) -> String {
        guard input.contains(command) else { return input }
        var result = ""
        var idx = input.startIndex

        while idx < input.endIndex {
            guard let range = input[idx...].range(of: command) else {
                result.append(contentsOf: input[idx...])
                break
            }
            result.append(contentsOf: input[idx..<range.lowerBound])
            var cursor = range.upperBound
            if cursor < input.endIndex && input[cursor].isLetter {
                result.append(contentsOf: input[range])
                idx = cursor
                continue
            }
            while cursor < input.endIndex && input[cursor] == " " {
                cursor = input.index(after: cursor)
            }
            if let (content, nextIdx) = readBraceGroup(in: input, startingAt: cursor) {
                result.append(transform(content))
                idx = nextIdx
            } else if cursor < input.endIndex && input[cursor] != "{" {
                // e.g. `\bar x` without braces
                if command == "\\bar" || command == "\\overline" {
                    let ch = String(input[cursor])
                    result.append(transform(ch))
                    idx = input.index(after: cursor)
                } else {
                    result.append(contentsOf: input[range])
                    idx = range.upperBound
                }
            } else {
                // Incomplete brace while streaming
                result.append(contentsOf: input[cursor...].replacingOccurrences(of: "{", with: ""))
                break
            }
        }
        return result
    }

    private static func replaceFractionCommand(
        _ input: String,
        command: String,
        allowStacked: Bool
    ) -> String {
        guard input.contains(command) else { return input }
        var result = ""
        var idx = input.startIndex

        while idx < input.endIndex {
            guard let range = input[idx...].range(of: command) else {
                result.append(contentsOf: input[idx...])
                break
            }
            result.append(contentsOf: input[idx..<range.lowerBound])
            var cursor = range.upperBound
            while cursor < input.endIndex && input[cursor] == " " {
                cursor = input.index(after: cursor)
            }

            guard let (rawNum, afterNum) = readBraceOrSingleToken(in: input, startingAt: cursor) else {
                // Incomplete fraction while streaming: show clean readable fragment
                result.append(contentsOf: input[cursor...].replacingOccurrences(of: "{", with: ""))
                break
            }
            cursor = afterNum
            while cursor < input.endIndex && input[cursor] == " " {
                cursor = input.index(after: cursor)
            }

            guard let (rawDen, afterDen) = readBraceOrSingleToken(in: input, startingAt: cursor) else {
                let num = convertMathBody(rawNum, allowStackedFractions: false)
                result.append("(\(num)) / ...")
                break
            }

            let num = convertMathBody(rawNum, allowStackedFractions: false).trimmingCharacters(in: .whitespaces)
            let den = convertMathBody(rawDen, allowStackedFractions: false).trimmingCharacters(in: .whitespaces)

            if allowStacked && !num.contains("\n") && !den.contains("\n") && !num.contains("[[") && !den.contains("[[") {
                result.append("[[\(num)|\(den)]]")
            } else {
                let numText = needsParensInInlineFraction(num) ? "(\(num))" : num
                let denText = needsParensInInlineFraction(den) ? "(\(den))" : den
                result.append("\(numText)/\(denText)")
            }
            idx = afterDen
        }
        return result
    }

    private static func needsParensInInlineFraction(_ text: String) -> Bool {
        text.contains("+") || text.contains("-") || text.contains("−") || text.contains(" ")
    }

    private static func replaceSqrtCommand(_ input: String) -> String {
        guard input.contains("\\sqrt") else { return input }
        var result = ""
        var idx = input.startIndex

        while idx < input.endIndex {
            guard let range = input[idx...].range(of: "\\sqrt") else {
                result.append(contentsOf: input[idx...])
                break
            }
            result.append(contentsOf: input[idx..<range.lowerBound])
            var cursor = range.upperBound
            while cursor < input.endIndex && input[cursor] == " " {
                cursor = input.index(after: cursor)
            }

            var rootPrefix = "√"
            if cursor < input.endIndex && input[cursor] == "[" {
                if let closeBracket = input[cursor...].firstIndex(of: "]") {
                    let orderStr = String(input[input.index(after: cursor)..<closeBracket])
                        .trimmingCharacters(in: .whitespaces)
                    if orderStr == "3" {
                        rootPrefix = "∛"
                    } else if orderStr == "4" {
                        rootPrefix = "∜"
                    } else if let mapped = mapChars(orderStr, using: superscriptMap) {
                        rootPrefix = "\(mapped)√"
                    } else {
                        rootPrefix = "\(orderStr)√"
                    }
                    cursor = input.index(after: closeBracket)
                    while cursor < input.endIndex && input[cursor] == " " {
                        cursor = input.index(after: cursor)
                    }
                }
            }

            if let (rawBody, afterBody) = readBraceOrSingleToken(in: input, startingAt: cursor) {
                let body = convertMathBody(rawBody, allowStackedFractions: false).trimmingCharacters(in: .whitespaces)
                if body.count == 1 {
                    result.append("\(rootPrefix)\(body)")
                } else {
                    result.append("\(rootPrefix)(\(body))")
                }
                idx = afterBody
            } else {
                result.append(rootPrefix)
                idx = cursor
            }
        }
        return result
    }

    private static func convertScripts(
        _ input: String,
        marker: Character,
        map: [Character: Character],
        fallbackPrefix: String
    ) -> String {
        guard input.contains(marker) else { return input }
        var result = ""
        var idx = input.startIndex

        while idx < input.endIndex {
            let ch = input[idx]
            if ch != marker {
                result.append(ch)
                idx = input.index(after: idx)
                continue
            }

            let nextIdx = input.index(after: idx)
            guard nextIdx < input.endIndex else {
                result.append(ch)
                break
            }

            if input[nextIdx] == "{" {
                if let (content, afterBrace) = readBraceGroup(in: input, startingAt: nextIdx) {
                    let cleaned = content.trimmingCharacters(in: .whitespaces)
                    if let mapped = mapChars(cleaned, using: map) {
                        result.append(mapped)
                    } else {
                        result.append("\(fallbackPrefix)(\(cleaned))")
                    }
                    idx = afterBrace
                    continue
                }
                // Incomplete brace during streaming
                result.append(ch)
                idx = nextIdx
                continue
            }

            let singleChar = input[nextIdx]
            if let mappedChar = map[singleChar] {
                result.append(mappedChar)
                idx = input.index(after: nextIdx)
            } else {
                result.append(ch)
                idx = nextIdx
            }
        }
        return result
    }

    private static func mapChars(_ text: String, using map: [Character: Character]) -> String? {
        guard !text.isEmpty else { return nil }
        var mapped = ""
        for ch in text {
            guard let target = map[ch] else { return nil }
            mapped.append(target)
        }
        return mapped
    }

    private static func applyOverline(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        var result = ""
        for ch in text {
            result.append(ch)
            if !ch.isWhitespace {
                result.append("\u{0304}")
            }
        }
        return result
    }

    private static func readBraceGroup(in input: String, startingAt start: String.Index) -> (String, String.Index)? {
        guard start < input.endIndex, input[start] == "{" else { return nil }
        var depth = 0
        var cursor = start
        let contentStart = input.index(after: start)

        while cursor < input.endIndex {
            let ch = input[cursor]
            if ch == "\\" {
                let escaped = input.index(after: cursor)
                if escaped < input.endIndex {
                    cursor = input.index(after: escaped)
                    continue
                }
            }
            if ch == "{" {
                depth += 1
            } else if ch == "}" {
                depth -= 1
                if depth == 0 {
                    let content = String(input[contentStart..<cursor])
                    return (content, input.index(after: cursor))
                }
            }
            cursor = input.index(after: cursor)
        }
        return nil
    }

    private static func readBraceOrSingleToken(in input: String, startingAt start: String.Index) -> (String, String.Index)? {
        guard start < input.endIndex else { return nil }
        if input[start] == "{" {
            return readBraceGroup(in: input, startingAt: start)
        }
        return (String(input[start]), input.index(after: start))
    }

    private static func cleanupLeftoverLatex(_ input: String) -> String {
        var text = input
        // Remove stray `\{` and `\}` -> `{` `}`? Keep literal brackets tidy
        text = text.replacingOccurrences(of: "\\{", with: "{")
        text = text.replacingOccurrences(of: "\\}", with: "}")
        // Remove stray `\%`, `\$`, `\&`
        text = text.replacingOccurrences(of: "\\%", with: "%")
        text = text.replacingOccurrences(of: "\\$", with: "$")
        text = text.replacingOccurrences(of: "\\&", with: "&")
        // Replace remaining `\command` words if they are only pure ASCII letters (like `\mathrm`)
        if let regex = try? NSRegularExpression(pattern: "\\\\([a-zA-Z]+)") {
            let range = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: "$1")
        }
        // Strip unmatched single LaTeX grouping braces only if there's no `[[...]]` collision
        return text
    }

    private static func normalizeWhitespace(_ input: String) -> String {
        let lines = input.components(separatedBy: "\n").map { line -> String in
            line.replacingOccurrences(of: "  +", with: " ", options: .regularExpression)
                .trimmingCharacters(in: .init(charactersIn: "\t"))
        }
        // Collapse 3+ consecutive blank lines into 2 max
        var compact: [String] = []
        var blankCount = 0
        for line in lines {
            if line.trimmingCharacters(in: .whitespaces).isEmpty {
                blankCount += 1
                if blankCount <= 1 {
                    compact.append("")
                }
            } else {
                blankCount = 0
                compact.append(line)
            }
        }
        return compact.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
