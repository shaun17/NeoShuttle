import XCTest
@testable import NeoShuttleCore

final class ConfigDocumentTests: XCTestCase {
    private let sample = """
    {
      // comment that JSON5 allows
      "_comments": ["keep me"],
      "terminal": "Seedmux.app",
      "iTerm_version": "nightly",
      "launch_at_login": false,
      "show_ssh_config_hosts": false,
      "ssh_config_ignore_hosts": [],
      "custom_terminals": { "Rio": { "launch": "rio {cmd}", "note": 1 } },
      "hosts": [
        { "name": "[aaa][---]Jump", "cmd": "shuttle-seedmux://run/1", "seedmux_id": "1",
          "seedmux_command": "expect ~/jump.exp", "inTerminal": "new", "theme": "basic" },
        { "Work": [
            { "name": "db", "cmd": "ssh db", "terminal": "rio" },
            { "Inner": [ { "name": "x", "cmd": "ls" } ] }
        ] },
      ]
    }
    """

    private func document() throws -> ConfigDocument {
        try ConfigDocument(data: Data(sample.utf8))
    }

    private func object(_ data: Data) throws -> NSDictionary {
        try XCTUnwrap(JSONSerialization.jsonObject(with: data, options: [.json5Allowed]) as? NSDictionary)
    }

    func testRoundTripKeepsEverything() throws {
        let original = try object(Data(sample.utf8))
        let saved = try object(try document().serialized())
        XCTAssertEqual(saved, original, "an unedited document must save to the same JSON")
    }

    func testSerializedOutputIsReadableAndOrdered() throws {
        let text = String(decoding: try document().serialized(), as: UTF8.self)
        let comments = try XCTUnwrap(text.range(of: "\"_comments\""))
        let hosts = try XCTUnwrap(text.range(of: "\"hosts\""))
        XCTAssertLessThan(comments.lowerBound, hosts.lowerBound)
        XCTAssertTrue(text.contains("\"ssh_config_ignore_hosts\": []"))
        XCTAssertTrue(text.contains("\"launch_at_login\": false"), "booleans must stay booleans")
        XCTAssertTrue(text.contains("\"note\": 1"), "integers must not gain a .0")
        // name comes before cmd inside an entry
        let name = try XCTUnwrap(text.range(of: "\"name\": \"db\""))
        let cmd = try XCTUnwrap(text.range(of: "\"cmd\": \"ssh db\""))
        XCTAssertLessThan(name.lowerBound, cmd.lowerBound)
    }

    func testSavedFileParsesToTheSameMenu() throws {
        let before = try ShuttleConfig.parse(Data(sample.utf8))
        let after = try ShuttleConfig.parse(try document().serialized())
        XCTAssertEqual(after.menu, before.menu)
        XCTAssertEqual(after.terminal, before.terminal)
        XCTAssertEqual(after.customTerminals, before.customTerminals)
    }

    func testSeedmuxEntriesEditTheRealCommand() throws {
        var doc = try document()
        let jump = try XCTUnwrap(doc.hosts.compactMap { if case .entry(let e) = $0 { e } else { nil } }.first)
        XCTAssertTrue(jump.usesSeedmuxCommand)
        XCTAssertEqual(jump.command, "expect ~/jump.exp")
        doc.updateEntry(jump.id) { $0.command = "expect ~/other.exp" }
        let saved = try object(doc.serialized())
        let entry = try XCTUnwrap((saved["hosts"] as? [NSDictionary])?.first)
        XCTAssertEqual(entry["seedmux_command"] as? String, "expect ~/other.exp")
        XCTAssertEqual(entry["cmd"] as? String, "shuttle-seedmux://run/1", "the bridge URL stays for old Shuttle")
        XCTAssertEqual(entry["seedmux_id"] as? String, "1")
    }

    func testMenuNameParts() {
        let name = MenuName(raw: "[aaa][---]Jump")
        XCTAssertEqual(name, MenuName(sortKey: "aaa", separatorAfter: true, title: "Jump"))
        XCTAssertEqual(name.raw, "[aaa]Jump[---]")
        XCTAssertEqual(MenuName(raw: name.raw), name)
        XCTAssertEqual(MenuName(sortKey: "AB", separatorAfter: false, title: "x").raw, "x", "invalid keys are dropped")
        XCTAssertEqual(MenuName(raw: "plain"), MenuName(title: "plain"))
    }

    func testClearingOptionalFieldsRemovesKeys() throws {
        var doc = try document()
        let jump = try XCTUnwrap(doc.hosts.first?.id)
        doc.updateEntry(jump) { $0.theme = ""; $0.mode = nil }
        let entry = try XCTUnwrap((try object(doc.serialized())["hosts"] as? [NSDictionary])?.first)
        XCTAssertNil(entry["theme"])
        XCTAssertNil(entry["inTerminal"])
    }

    func testInsertMoveAndRemove() throws {
        var doc = try document()
        let work = try XCTUnwrap(doc.groupPaths().first { $0.path == "Work" }?.id)
        let inner = try XCTUnwrap(doc.groupPaths().first { $0.path == "Work / Inner" }?.id)

        let added = ConfigEntry(name: "new", command: "uptime")
        doc.insert(.entry(added), into: inner)
        XCTAssertEqual(doc.parentGroup(of: added.id), inner)

        doc.move(added.id, into: nil, ssh: [])
        XCTAssertNil(doc.parentGroup(of: added.id))
        XCTAssertNotNil(doc.entry(added.id))

        doc.move(work, into: inner, ssh: [])
        XCTAssertEqual(doc.parentGroup(of: inner), work, "a group can't move into its own descendant")

        XCTAssertNotNil(doc.remove(work))
        XCTAssertNil(doc.node(inner))
        XCTAssertEqual(doc.groupPaths().count, 0)
    }

    private func names(_ nodes: [ConfigNode]) -> [String] { nodes.map(\.rawName) }

    func testMovingToAPosition() throws {
        var doc = ConfigDocument(hosts: ["a", "b", "c", "d"].map { .entry(ConfigEntry(name: $0, command: "ls")) })
        let ids = doc.hosts.map(\.id)
        doc.move(ids[0], into: nil, at: 3, ssh: [])
        XCTAssertEqual(names(doc.hosts), ["b", "c", "a", "d"], "down: lands before the item that was at 3")
        XCTAssertEqual(doc.menuOrder, .manual)
        doc.move(ids[3], into: nil, at: 0, ssh: [])
        XCTAssertEqual(names(doc.hosts), ["d", "b", "c", "a"], "up")
        doc.move(ids[1], into: nil, at: 1, ssh: [])
        doc.move(ids[1], into: nil, at: 2, ssh: [])
        XCTAssertEqual(names(doc.hosts), ["d", "b", "c", "a"], "either side of itself is where it already is")
        doc.move(ids[3], into: nil, at: 99, ssh: [])
        XCTAssertEqual(names(doc.hosts), ["b", "c", "a", "d"])

        let group = ConfigGroup(name: "G", children: [.entry(ConfigEntry(name: "x", command: "ls"))])
        doc.insert(.group(group), into: nil, at: 1)
        doc.move(ids[3], into: group.id, at: 0, ssh: [])
        XCTAssertEqual(names(doc.hosts), ["b", "G", "c", "a"])
        XCTAssertEqual(names(doc.children(of: group.id)), ["d", "x"])
        let before = doc
        doc.move(group.id, into: group.id, ssh: [])
        doc.move(ids[0], into: UUID(), ssh: [])
        XCTAssertEqual(doc, before, "into itself, or a group that doesn't exist")
    }

    func testSwitchingToManualOrderKeepsWhatIsShown() throws {
        var doc = try ConfigDocument(data: Data("""
        { "show_ssh_config_hosts": false, "hosts": [
          { "name": "b", "cmd": "1" }, { "name": "[aaa]z", "cmd": "2" },
          { "Work": [ { "name": "y", "cmd": "3" }, { "name": "x", "cmd": "4" }, { "Sub": [] } ] }
        ] }
        """.utf8))
        let before = try ShuttleConfig.parse(doc.serialized()).menu
        doc.setMenuOrder(.manual, ssh: [])
        XCTAssertEqual(names(doc.hosts), ["Work", "[aaa]z", "b"])
        XCTAssertEqual(try ShuttleConfig.parse(doc.serialized()).menu, before)

        // Now an entry can go above a group, and the menu follows after a save.
        doc.move(doc.hosts[2].id, into: nil, at: 0, ssh: [])
        XCTAssertEqual(try ShuttleConfig.parse(doc.serialized()).menu.map(\.title), ["b", "Work", "z"])

        doc.setMenuOrder(.name, ssh: [])
        XCTAssertNil(doc.string("menu_order"), "the default leaves no key behind")
        XCTAssertEqual(try ShuttleConfig.parse(doc.serialized()).menu, before)
    }

    func testRenamingCustomTerminalUpdatesReferences() throws {
        var doc = try document()
        doc.setString("terminal", "Rio")
        let rio = try XCTUnwrap(doc.customTerminals.first?.id)
        doc.renameCustomTerminal(rio, to: "RioTerm")
        XCTAssertEqual(doc.string("terminal"), "RioTerm")
        let config = try ShuttleConfig.parse(doc.serialized())
        XCTAssertEqual(config.terminal, .custom(CustomTerminal(name: "RioTerm", method: .launch(template: "rio {cmd}"))))
        let work = try XCTUnwrap(config.menu.first { $0.title == "Work" })
        guard case .group(let children) = work.kind, case .host(let db) = children.last?.kind else {
            return XCTFail("unexpected tree")
        }
        XCTAssertEqual(db.terminal, config.terminal, "the entry that pointed at rio follows the rename")
    }

    func testAllEntriesAndBulkUpdate() throws {
        var doc = try document()
        XCTAssertEqual(doc.allEntries.map(\.menuName.title), ["Jump", "db", "x"], "nested groups included, file order")
        XCTAssertEqual(doc.allEntries.compactMap(\.mode), ["new"])
        doc.updateAllEntries { $0.mode = nil }
        XCTAssertTrue(doc.allEntries.allSatisfy { $0.mode == nil })
        let saved = try object(doc.serialized())
        XCTAssertFalse(String(describing: saved).contains("inTerminal"), "cleared modes leave no key behind")
    }

    func testKeystrokeTerminalSerialization() throws {
        var doc = ConfigDocument()
        doc.customTerminals = [CustomTerminalSpec(name: "Hyper", kind: .keystroke, app: "Hyper", delay: 1.5)]
        let config = try ShuttleConfig.parse(doc.serialized())
        XCTAssertEqual(config.customTerminals, [CustomTerminal(name: "Hyper", method: .keystroke(app: "Hyper", delay: 1.5))])
    }
}
