import XCTest
@testable import NeoShuttleCore

/// Hosts from ~/.ssh/config that were given a place in the menu.
final class SSHPlacementTests: XCTestCase {
    private let hosts = ["box", "nas", "Work/db", "Lab/pi", "Lab/Deep/x"].map { SSHHost(alias: $0, name: $0) }

    private func items(_ document: ConfigDocument) -> [SSHItem] {
        ShuttleConfig.sshItems(hosts, ignoreHosts: document.strings("ssh_config_ignore_hosts"), ignoreKeywords: [])
    }

    private func document(_ hosts: String, manual: Bool = false) throws -> ConfigDocument {
        try ConfigDocument(data: Data("{ \(manual ? #""menu_order": "manual","# : "") \"hosts\": [\(hosts)] }".utf8))
    }

    private let sample = """
        { "name": "api", "cmd": "1" }, { "name": "top", "cmd": "2" },
        { "Home": [ { "name": "tv", "cmd": "3" } ] },
        { "Work": [ { "name": "ci", "cmd": "4" }, { "Inner": [ { "name": "y", "cmd": "5" } ] } ] }
        """

    private func shown(_ rows: [HostRow]) -> String {
        rows.map { $0.title + ($0.children.map { "(\(shown($0)))" } ?? "") }.joined(separator: " ")
    }

    private func shown(_ nodes: [MenuNode]) -> String {
        nodes.map { node in
            if case .group(let children) = node.kind { "\(node.title)(\(shown(children)))" } else { node.title }
        }.joined(separator: " ")
    }

    private func shown(_ document: ConfigDocument) -> String { shown(document.rows(ssh: items(document))) }

    /// What the menu bar shows once the document is saved.
    private func menu(_ document: ConfigDocument) throws -> String {
        shown(try ShuttleConfig.parse(document.serialized()) { hosts }.menu)
    }

    private func all(_ rows: [HostRow]) -> [HostRow] { rows.flatMap { [$0] + all($0.children ?? []) } }

    private func id(_ title: String, _ document: ConfigDocument) throws -> UUID {
        try XCTUnwrap(all(document.rows(ssh: items(document))).first { $0.title == title }?.id, title)
    }

    private func fileText(_ document: ConfigDocument) -> String { String(decoding: document.serialized(), as: UTF8.self) }

    func testSeparatorsDoNotChangeTheOrderOrSplitGroups() throws {
        var doc = try document(sample)
        let before = shown(doc)
        for title in ["Work", "Inner", "top"] {
            let id = try id(title, doc)
            doc.updateEntry(id) { $0.menuName.separatorAfter = true }
            doc.updateGroup(id) { $0.menuName.separatorAfter = true }
            XCTAssertEqual(shown(doc), before, title)
            XCTAssertEqual(try menu(doc), before, title)
        }
    }

    func testDraggingAHostGivesItAPlace() throws {
        var doc = try document(sample)
        XCTAssertEqual(shown(doc), "Home(tv) Lab(Deep(x) pi) Work(Inner(y) ci db) api box nas top")
        doc.move(try id("nas", doc), into: nil, at: 0, ssh: items(doc))
        XCTAssertEqual(shown(doc), "nas Home(tv) Lab(Deep(x) pi) Work(Inner(y) ci db) api box top", "nothing else moves")
        XCTAssertEqual(try menu(doc), shown(doc))

        let config = try ShuttleConfig.parse(doc.serialized()) { hosts }
        guard case .host(let nas) = config.menu[0].kind else { return XCTFail("not a host") }
        XCTAssertEqual(nas, HostEntry(name: "nas", command: "ssh nas"))
        let saved = try XCTUnwrap(JSONSerialization.jsonObject(with: doc.serialized()) as? [String: Any])
        XCTAssertEqual((saved["hosts"] as? [Any])?.first as? [String: String],
                       ["name": "nas", "cmd": "ssh nas", "ssh_host": "nas"], "an entry the original Shuttle can run")
    }

    func testMovingIntoAGroupKeepsNameOrder() throws {
        var doc = try document(sample)
        doc.move(try id("box", doc), into: try id("Home", doc), ssh: items(doc))
        XCTAssertEqual(doc.menuOrder, .name)
        XCTAssertEqual(shown(doc), "Home(box tv) Lab(Deep(x) pi) Work(Inner(y) ci db) api nas top")
        XCTAssertEqual(try menu(doc), shown(doc))
        XCTAssertEqual(doc.hosts.map(\.rawName), ["api", "top", "Home", "Work"], "the file's own order is left alone")
        let before = doc
        doc.move(try id("nas", doc), into: nil, ssh: items(doc))
        XCTAssertEqual(doc, before, "already at the top level")
    }

    func testHostsFollowTheirGroupAndEmptyGroupsGoAway() throws {
        var doc = try document(sample)
        doc.move(try id("Lab", doc), into: try id("Home", doc), ssh: items(doc))
        XCTAssertEqual(shown(doc), "Home(Lab(Deep(x) pi) tv) Work(Inner(y) ci db) api box nas top")
        doc.move(try id("Work", doc), into: try id("Home", doc), ssh: items(doc))
        XCTAssertEqual(shown(doc), "Home(Lab(Deep(x) pi) Work(Inner(y) ci db) tv) api box nas top")
        XCTAssertEqual(try menu(doc), shown(doc))

        doc = try document(sample)
        doc.move(try id("x", doc), into: nil, at: 2, ssh: items(doc))
        XCTAssertEqual(shown(doc), "Home(tv) Lab(pi) x Work(Inner(y) ci db) api box nas top")
        XCTAssertEqual(try menu(doc), shown(doc))
    }

    func testOnlyNeededPlacesAreWritten() throws {
        var doc = try document(#"{ "name": "a", "cmd": "1" }, { "name": "b", "cmd": "2" }"#, manual: true)
        XCTAssertEqual(shown(doc), "a b box nas Work(db) Lab(pi Deep(x))")
        doc.move(doc.hosts[1].id, into: nil, at: 0, ssh: items(doc))
        XCTAssertFalse(fileText(doc).contains("ssh_host"), "hosts at the end keep following ~/.ssh/config")
        doc.move(doc.hosts[0].id, into: nil, at: 3, ssh: items(doc))
        XCTAssertEqual(shown(doc), "a box b nas Work(db) Lab(pi Deep(x))")
        XCTAssertEqual(fileText(doc).components(separatedBy: "ssh_host").count, 2, "only box, which b comes after")
    }

    func testHiddenAndRemovedHostsKeepTheirPlace() throws {
        var doc = try document("""
            { "name": "a", "cmd": "1" }, { "name": "box", "cmd": "ssh box", "ssh_host": "box", "note": 1 },
            { "name": "old", "cmd": "ssh gone", "ssh_host": "gone" }, { "name": "b", "cmd": "2" }
            """, manual: true)
        doc.setStrings("ssh_config_ignore_hosts", ["box"])
        XCTAssertEqual(shown(doc), "a b nas Work(db) Lab(pi Deep(x))")
        XCTAssertEqual(try menu(doc), shown(doc))
        doc.move(try id("nas", doc), into: nil, at: 0, ssh: items(doc))
        XCTAssertEqual(doc.hosts.map(\.rawName), ["nas", "a", "box", "old", "b"])
        doc.setStrings("ssh_config_ignore_hosts", [])
        XCTAssertEqual(shown(doc), "nas a box b Work(db) Lab(pi Deep(x))", "shown again where it was")
        XCTAssertTrue(fileText(doc).contains("\"note\": 1"), "unknown keys survive")
        XCTAssertEqual(ConfigGroup(name: "", children: doc.hosts).entryCount, 2, "places aren't entries")
        XCTAssertEqual(shown(try ShuttleConfig.parse(doc.serialized()).menu), "a b", "no ssh hosts, no places")
    }

    func testAnAliasListedTwiceIsOneHost() {
        let twice = [SSHHost(alias: "a", name: "a"), SSHHost(alias: "a", name: "again")]
        XCTAssertEqual(ShuttleConfig.sshItems(twice, ignoreHosts: [], ignoreKeywords: []).map(\.leaf), ["a"])
    }

    /// Hundreds of drags: only the dragged row may move, and the settings window, the saved
    /// file and the menu bar must keep agreeing.
    func testRandomMovesKeepEverythingInStep() throws {
        var random = SeededRandom(state: 42)
        for _ in 0..<12 {
            var doc = try document(sample)
            for step in 0..<40 {
                let rows = doc.rows(ssh: items(doc))
                let row = try XCTUnwrap(all(rows).randomElement(using: &random))
                let group = ([nil] + all(rows).filter { $0.isGroup && !row.contains($0.id) }).randomElement(using: &random)!
                let siblings = group?.children ?? rows
                let index = Bool.random(using: &random) ? Int.random(in: 0...siblings.count, using: &random) : nil
                let context = "step \(step): \(row.title) -> \(group?.title ?? "top")@\(index.map(String.init) ?? "-") in \(shown(rows))"

                doc.move(row.id, into: group?.id, at: index, ssh: items(doc))

                let after = doc.rows(ssh: items(doc))
                if doc.menuOrder == .manual, index != nil {
                    var expected = rows
                    let (moved, parent, current) = try XCTUnwrap(HostRow.remove(row.id, from: &expected))
                    let target = parent == group?.id && current < index! ? index! - 1 : index!
                    XCTAssertTrue(HostRow.insert(moved, into: group?.id, at: target, in: &expected))
                    HostRow.removeEmptySSHGroups(from: &expected)
                    XCTAssertEqual(shown(after), shown(expected), context)
                }
                XCTAssertEqual(all(after).filter { !$0.isGroup }.map(\.title).sorted(),
                               all(rows).filter { !$0.isGroup }.map(\.title).sorted(), "nothing is lost: \(context)")
                XCTAssertEqual(try menu(doc), shown(after), context)
                let reloaded = try ConfigDocument(data: doc.serialized())
                XCTAssertEqual(shown(reloaded), shown(after), context)
            }
        }
    }
}

/// SplitMix64, so a failure can be reproduced.
private struct SeededRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
