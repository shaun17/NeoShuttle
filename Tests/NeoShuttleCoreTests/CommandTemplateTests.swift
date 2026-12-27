import XCTest
@testable import NeoShuttleCore

final class CommandTemplateTests: XCTestCase {
    private func fill(_ text: String, _ value: String) -> String {
        CommandTemplate(text).filled(with: ["x": value])
    }

    func testValuesInAnyLanguageAreKept() {
        let values = ["上海服务器", "臺灣伺服器", "サーバー", "한국어", "Привет", "Éàçœ", "مرحبا", "می\u{200C}خواهم", "नमस्ते", "สวัสดี",
                      "cafe\u{301}", "𠮷", "👨\u{200D}👩\u{200D}👧", "👍🏽"]
        for value in values {
            let filled = CommandTemplate(#"echo "{input:x}""#).filled(with: ["x": value])
            XCTAssertTrue(filled.unicodeScalars.elementsEqual("echo \"\(value)\"".unicodeScalars), filled)
        }
    }

    func testFindsInputsInOrderAndAsksOncePerLabel() {
        let template = CommandTemplate("tail -n {input:行数=200} /log/{input: 服务名 }.log # {input:行数} {input:服务名=akali}")
        XCTAssertEqual(template.inputs, [
            .init(label: "行数", defaultValue: "200"),
            .init(label: "服务名", defaultValue: "akali"),
        ])
        XCTAssertEqual(template.filled(with: ["行数": "50", "服务名": "annie"]),
                       "tail -n 50 /log/annie.log # 50 annie")
    }

    func testOrdinaryBracesAreNotInputs() {
        for command in ["awk '{print $1}'", "echo {a,b} ${HOME}", "echo {input} {input:} {input: } {input:=x}", "ssh box"] {
            let template = CommandTemplate(command)
            XCTAssertEqual(template.inputs, [], command)
            XCTAssertEqual(template.filled(with: ["x": "y"]), command)
        }
    }

    func testBlankValuesKeepThePlaceholder() {
        XCTAssertEqual(fill("rm -r /tmp/{input:x=a}", "  \n"), "rm -r /tmp/{input:x=a}")
        XCTAssertEqual(CommandTemplate("ls {input:x}").filled(with: [:]), "ls {input:x}")
        XCTAssertTrue(CommandTemplate.isBlank(" \n\t"))
        XCTAssertFalse(CommandTemplate.isBlank(" a "))
    }

    func testValuesAreQuotedOnlyWhenNeeded() {
        XCTAssertEqual(fill("tail /log/{input:x}.log", "hk-akali"), "tail /log/hk-akali.log")
        XCTAssertEqual(fill("ls {input:x}", "~/My Files"), "ls ~/'My Files'")
        XCTAssertEqual(fill("ls {input:x}", "a; b"), "ls 'a; b'")
        XCTAssertEqual(fill(#"grep "{input:x}" f"#, "two words"), #"grep "two words" f"#)
    }

    func testPastedLineBreaksCannotRunAnything() {
        XCTAssertEqual(fill("echo {input:x}", " a\nrm b\r\n"), "echo 'a rm b'")
        XCTAssertEqual(fill("echo {input:x}", "a\u{1B}\tb"), "echo 'a  b'")
    }

    /// Runs the filled commands, so the quoting is judged by real shells.
    func testShellReceivesTheExactValue() throws {
        let values = ["plain", "two words", "it's", #"say "hi""#, "$HOME `id` $(id)", #"back\slash"#,
                      "a;b|c&d>e", "*", "wow!", "#no", "=ls", "-n", "中文"]
        let templates = [
            (#"printf '%s\0' {input:x}"#, ""),
            (#"printf '%s\0' "{input:x}""#, ""),
            (#"printf '%s\0' '{input:x}'"#, ""),
            (#"printf '%s\0' "it's {input:x}""#, "it's "),
            (#"printf '%s\0' \"{input:x}"#, "\""),
        ]
        let cases = templates.flatMap { template, prefix in
            values.map { (command: fill(template, $0), expected: prefix + $0) }
        }
        for shell in ["/bin/zsh", "/bin/bash"] {
            // One process per shell: starting one per case takes seconds.
            let process = Process()
            process.executableURL = URL(fileURLWithPath: shell)
            process.arguments = ["-c", cases.map(\.command).joined(separator: "\n")]
            let output = Pipe()
            process.standardOutput = output
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let received = String(decoding: data, as: UTF8.self).components(separatedBy: "\0").dropLast()
            XCTAssertEqual(received.count, cases.count, shell)
            for (value, item) in zip(received, cases) {
                XCTAssertEqual(value, item.expected, "\(shell): \(item.command)")
            }
        }
    }

    func testLinksArePercentEncodedAndStillOpen() throws {
        let config = try ShuttleConfig.parse(Data("{}".utf8))
        let command = fill("https://example.com/{input:x}?q={input:x}&n=1", "组/a b&c")
        XCTAssertEqual(command, "https://example.com/%E7%BB%84/a%20b%26c?q=%E7%BB%84/a%20b%26c&n=1")
        XCTAssertEqual(config.action(for: HostEntry(name: "a", command: command)),
                       .openURL(try XCTUnwrap(URL(string: command))))
        // A label with a space must not stop the command from being recognised as a link.
        XCTAssertEqual(CommandTemplate("https://e.com/{input:my page}").filled(with: ["my page": "a b"]),
                       "https://e.com/a%20b")
    }
}
