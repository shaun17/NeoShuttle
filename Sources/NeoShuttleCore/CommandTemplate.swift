import Foundation

/// A command with `{input:label}` or `{input:label=default}` placeholders, filled in before it runs.
public struct CommandTemplate: Sendable, Equatable {
    public struct Input: Sendable, Equatable, Identifiable {
        public var label: String
        public var defaultValue: String

        public var id: String { label }
    }

    public let text: String
    /// In order of appearance. A label used more than once is asked for once.
    public let inputs: [Input]

    public init(_ text: String) {
        self.text = text
        var inputs: [Input] = []
        for match in text.matches(of: Self.placeholder) {
            let label = String(match.1)
            let defaultValue = match.2.map(String.init) ?? ""
            if let index = inputs.firstIndex(where: { $0.label == label }) {
                if inputs[index].defaultValue.isEmpty { inputs[index].defaultValue = defaultValue }
            } else {
                inputs.append(Input(label: label, defaultValue: defaultValue))
            }
        }
        self.inputs = inputs
    }

    /// Puts each value in as literal text: percent-encoded in a link, otherwise quoted for the
    /// spot it lands in, and only when it needs to be. Blank inputs keep their placeholder.
    public func filled(with values: [String: String]) -> String {
        let isLink = CommandLink.matches(text.replacing(Self.placeholder, with: "x"))
        var result = ""
        var quotes = QuoteState.none
        var position = text.startIndex
        for match in text.matches(of: Self.placeholder) {
            let literal = text[position..<match.range.lowerBound]
            result += literal
            quotes.advance(over: literal)
            position = match.range.upperBound

            let value = Self.clean(values[String(match.1)] ?? "")
            if value.isEmpty {
                result += text[match.range]
            } else {
                result += isLink ? Self.percentEncoded(value) : quotes.embed(value)
            }
        }
        return result + text[position...]
    }

    public static func isBlank(_ value: String) -> Bool { clean(value).isEmpty }

    private static var placeholder: Regex<(Substring, Substring, Substring?)> {
        #/\{input:[ \t]*([^{}=\s](?:[^{}=\n]*[^{}=\s])?)[ \t]*(?:=([^{}\n]*))?\}/#
    }

    /// Commands are typed into a terminal, where a pasted line break or control character
    /// would act as a key press. Not `CharacterSet.controlCharacters`: it also has the invisible
    /// joiners that emoji and some languages need inside a word.
    private static func clean(_ value: String) -> String {
        String(String.UnicodeScalarView(value.unicodeScalars.map {
            $0.properties.generalCategory == .control || CharacterSet.newlines.contains($0) ? " " : $0
        })).trimmingCharacters(in: .whitespaces)
    }

    /// `/`, `:` and `@` stay readable: they are valid in paths and queries, and a value may be `group/project`.
    private static func percentEncoded(_ value: String) -> String {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~/:@")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}

/// Which shell quotes are open at a point in a command.
private enum QuoteState {
    case none, single, double

    mutating func advance(over text: Substring) {
        var escaped = false
        for character in text {
            if escaped {
                escaped = false
                continue
            }
            switch (self, character) {
            case (.none, "\\"), (.double, "\\"): escaped = true
            case (.none, "'"): self = .single
            case (.none, "\""): self = .double
            case (.single, "'"), (.double, "\""): self = .none
            default: break
            }
        }
    }

    func embed(_ value: String) -> String {
        switch self {
        case .none:
            // A leading ~/ has to stay outside the quotes to mean the home directory.
            if value.hasPrefix("~/") { return "~/" + Self.word(String(value.dropFirst(2))) }
            return Self.word(value)
        case .single:
            return value.replacingOccurrences(of: "'", with: "'\\''")
        case .double:
            // Close the double quotes around a single-quoted value; escaping with a backslash
            // would not protect `!` in an interactive shell.
            return value.contains(#/[\\"$`!]/#) ? "\"\(ShellQuote.quote(value))\"" : value
        }
    }

    private static func word(_ value: String) -> String {
        value.wholeMatch(of: #/[A-Za-z0-9_@%+:,.\/\-]*/#) != nil ? value : ShellQuote.quote(value)
    }
}

/// A command that is just a link, which is opened instead of typed into a terminal.
enum CommandLink {
    static func matches(_ command: String) -> Bool {
        command.wholeMatch(of: #/\s*[A-Za-z][A-Za-z0-9+.\-]*:\/\/\S+\s*/#) != nil
    }
}
