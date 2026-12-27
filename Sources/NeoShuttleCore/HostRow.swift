import CryptoKit
import Foundation

/// An ssh_config host as the menu shows it.
public struct SSHItem: Sendable, Equatable, Identifiable {
    public let host: SSHHost
    /// Where the host's name puts it, unless the config gives it another place.
    public let groups: [String]
    public let leaf: String

    /// Stable across reloads, so the selection survives re-reading ~/.ssh/config.
    public var id: UUID { Self.id(alias: host.alias) }
    public var command: String { Self.command(alias: host.alias) }

    static func id(alias: String) -> UUID { UUID.stable("ssh:\(alias)") }
    static func command(alias: String) -> String { "ssh \(alias)" }
}

extension UUID {
    /// A name-based UUID: the same key always gives the same UUID.
    static func stable(_ key: String) -> UUID {
        var bytes = Array(Insecure.MD5.hash(data: Data(key.utf8)))
        bytes[6] = (bytes[6] & 0x0F) | 0x30
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}

/// The settings window's tree, in the order the menu shows it, ssh_config hosts included.
public struct HostRow: Sendable, Identifiable, Hashable {
    public enum Kind: Sendable, Hashable {
        case entry
        case group
        /// A host from ~/.ssh/config (read-only).
        case ssh
        /// A group that exists only because an ssh_config host name contains `/`.
        case sshGroup
    }

    public let id: UUID
    /// The raw name, which the menu sorts by.
    public let sortName: String
    public let title: String
    public let detail: String?
    public let kind: Kind
    public let separatorAfter: Bool
    /// Set for ssh hosts.
    let sshAlias: String?
    /// False for what only ~/.ssh/config has: hosts without a place in the file, and their groups.
    public let isInConfig: Bool
    public var children: [HostRow]?

    public var isGroup: Bool { kind == .group || kind == .sshGroup }

    public static func build(_ nodes: [ConfigNode], ssh: [SSHItem], order: ItemOrder) -> [HostRow] {
        let items = Dictionary(ssh.map { ($0.host.alias, $0) }, uniquingKeysWith: { first, _ in first })
        var placed = Set<String>()
        var rows = build(nodes, items: items, placed: &placed)
        for item in ssh where placed.insert(item.host.alias).inserted {
            insert(item, path: item.groups[...], parentPath: "", into: &rows)
        }
        return order == .name ? sorted(rows) : rows
    }

    private static func build(_ nodes: [ConfigNode], items: [String: SSHItem], placed: inout Set<String>) -> [HostRow] {
        var rows: [HostRow] = []
        for node in nodes {
            switch node {
            case .entry(let entry):
                let name = entry.menuName
                rows.append(HostRow(
                    id: entry.id, sortName: entry.name, title: name.title.isEmpty ? String(localized: "（未命名）") : name.title,
                    detail: entry.terminal, kind: .entry, separatorAfter: name.separatorAfter,
                    sshAlias: nil, isInConfig: true, children: nil))
            case .group(let group):
                let name = group.menuName
                rows.append(HostRow(
                    id: group.id, sortName: group.name, title: name.title.isEmpty ? String(localized: "（未命名分组）") : name.title,
                    detail: nil, kind: .group, separatorAfter: name.separatorAfter,
                    sshAlias: nil, isInConfig: true, children: build(group.children, items: items, placed: &placed)))
            case .ssh(let host):
                // A host that is hidden, or gone from ~/.ssh/config, isn't shown.
                guard let item = items[host.alias], placed.insert(host.alias).inserted else { continue }
                rows.append(HostRow(item, isInConfig: true))
            }
        }
        return rows
    }

    private init(id: UUID, sortName: String, title: String, detail: String?, kind: Kind, separatorAfter: Bool,
                 sshAlias: String?, isInConfig: Bool, children: [HostRow]?) {
        self.id = id
        self.sortName = sortName
        self.title = title
        self.detail = detail
        self.kind = kind
        self.separatorAfter = separatorAfter
        self.sshAlias = sshAlias
        self.isInConfig = isInConfig
        self.children = children
    }

    private init(_ item: SSHItem, isInConfig: Bool) {
        self.init(id: item.id, sortName: item.leaf, title: item.leaf, detail: "ssh", kind: .ssh, separatorAfter: false,
                  sshAlias: item.host.alias, isInConfig: isInConfig, children: nil)
    }

    /// Mirrors how the menu merges ssh hosts: into a config group with the same name, or a new group.
    private static func insert(_ item: SSHItem, path: ArraySlice<String>, parentPath: String, into rows: inout [HostRow]) {
        guard let head = path.first else {
            rows.append(HostRow(item, isInConfig: false))
            return
        }
        let groupPath = parentPath + "/" + head
        if let index = rows.lastIndex(where: { $0.isGroup && MenuTitle.matches($0.sortName, head) }) {
            var children = rows[index].children ?? []
            insert(item, path: path.dropFirst(), parentPath: groupPath, into: &children)
            rows[index].children = children
        } else {
            var children: [HostRow] = []
            insert(item, path: path.dropFirst(), parentPath: groupPath, into: &children)
            rows.append(HostRow(id: UUID.stable("ssh-group:\(groupPath)"), sortName: head, title: head,
                                detail: nil, kind: .sshGroup, separatorAfter: false,
                                sshAlias: nil, isInConfig: false, children: children))
        }
    }

    private static func sorted(_ rows: [HostRow]) -> [HostRow] {
        let byName: (HostRow, HostRow) -> Bool = {
            $0.sortName.localizedCaseInsensitiveCompare($1.sortName) == .orderedAscending
        }
        let groups = rows.filter(\.isGroup).sorted(by: byName).map { group in
            var group = group
            group.children = sorted(group.children ?? [])
            return group
        }
        return groups + rows.filter { !$0.isGroup }.sorted(by: byName)
    }

    // MARK: Moving

    func contains(_ id: UUID) -> Bool {
        self.id == id || (children ?? []).contains { $0.contains(id) }
    }

    /// Takes a row out, with where it was; `parent` is nil at the top level.
    static func remove(_ id: UUID, from rows: inout [HostRow], parent: UUID? = nil) -> (row: HostRow, parent: UUID?, index: Int)? {
        if let index = rows.firstIndex(where: { $0.id == id }) {
            return (rows.remove(at: index), parent, index)
        }
        for index in rows.indices {
            var children = rows[index].children ?? []
            if let removed = remove(id, from: &children, parent: rows[index].id) {
                rows[index].children = children
                return removed
            }
        }
        return nil
    }

    /// A group that came from ssh host names goes away with its last host.
    static func removeEmptySSHGroups(from rows: inout [HostRow]) {
        for index in rows.indices {
            var children = rows[index].children ?? []
            guard !children.isEmpty else { continue }
            removeEmptySSHGroups(from: &children)
            rows[index].children = children
        }
        rows.removeAll { $0.kind == .sshGroup && $0.children?.isEmpty != false }
    }

    /// False when there is no such group.
    static func insert(_ row: HostRow, into groupID: UUID?, at position: Int?, in rows: inout [HostRow]) -> Bool {
        guard let groupID else {
            rows.insert(row, at: min(max(position ?? rows.count, 0), rows.count))
            return true
        }
        for index in rows.indices where rows[index].isGroup {
            var children = rows[index].children ?? []
            if insert(row, into: rows[index].id == groupID ? nil : groupID, at: position, in: &children) {
                rows[index].children = children
                return true
            }
        }
        return false
    }
}

extension ConfigDocument {
    public func rows(ssh: [SSHItem]) -> [HostRow] {
        HostRow.build(hosts, ssh: ssh, order: menuOrder)
    }

    /// Switching to manual order starts from the order currently shown, so nothing jumps.
    public mutating func setMenuOrder(_ order: ItemOrder, ssh: [SSHItem]) {
        guard order != menuOrder else { return }
        let shown = rows(ssh: ssh)
        // Sorting by name is the default and needs no key.
        setString("menu_order", order == .manual ? order.rawValue : nil)
        if order == .manual { arrange(as: shown, ssh: ssh, moved: nil, pinsMoved: false) }
    }

    /// Moves a shown row, an ssh host included, into a group or to the top level.
    ///
    /// `index` is a position among the rows shown there, the moved one included. Positions only
    /// hold in manual order, so giving one switches to it. A group can't go into itself.
    public mutating func move(_ id: UUID, into groupID: UUID?, at index: Int? = nil, ssh: [SSHItem]) {
        var rows = rows(ssh: ssh)
        guard let (row, parent, current) = HostRow.remove(id, from: &rows),
              // Already there, and the name decides where in the group.
              index != nil || parent != groupID || menuOrder == .manual
        else { return }
        // Taking the row out moved everything after it up by one.
        let target = index.map { parent == groupID && current < $0 ? $0 - 1 : $0 }
        guard HostRow.insert(row, into: groupID, at: target, in: &rows) else { return }
        HostRow.removeEmptySSHGroups(from: &rows)
        if index != nil { setString("menu_order", ItemOrder.manual.rawValue) }
        arrange(as: rows, ssh: ssh, moved: id, pinsMoved: parent != groupID)
    }

    /// Rewrites `hosts` so that it shows `rows`.
    ///
    /// Hosts without a place in the file go to the end, in the order of ~/.ssh/config. So an ssh
    /// host only gets a place if that isn't where it is shown; the others keep following the config.
    private mutating func arrange(as rows: [HostRow], ssh: [SSHItem], moved: UUID?, pinsMoved: Bool) {
        let original = self
        let isManual = menuOrder == .manual
        let ranks = Dictionary(ssh.enumerated().map { ($1.host.alias, $0) }, uniquingKeysWith: { first, _ in first })
        func rank(_ row: HostRow) -> Int {
            row.sshAlias.flatMap { ranks[$0] } ?? (row.children ?? []).map(rank).min() ?? .max
        }

        func nodes(for shown: [HostRow], in groupID: UUID?, pinned: Bool) -> [ConfigNode] {
            func needsPlace(_ row: HostRow) -> Bool {
                pinned || row.isInConfig || row.id == moved || !placed(row.children ?? []).isEmpty
            }
            func placed(_ rows: [HostRow]) -> [HostRow] {
                // Sorted by name, a place only says which group something is in.
                guard isManual else { return rows.filter(needsPlace) }
                var count = rows.count
                while count > 0, !needsPlace(rows[count - 1]),
                      count == rows.count || rank(rows[count - 1]) < rank(rows[count]) { count -= 1 }
                return Array(rows.prefix(count))
            }
            var result = placed(shown).map { row -> ConfigNode in
                if let alias = row.sshAlias {
                    return original.node(row.id) ?? .ssh(ConfigSSHHost(alias: alias, name: row.sortName))
                }
                if case .entry(let entry) = original.node(row.id) { return .entry(entry) }
                var group = original.group(row.id) ?? ConfigGroup(id: row.id, name: row.sortName)
                group.children = nodes(for: row.children ?? [], in: row.id, pinned: pinned || (pinsMoved && row.id == moved))
                return .group(group)
            }

            let previous = original.children(of: groupID)
            if !isManual {
                // The menu sorts by itself, so leave the file's own order alone.
                let positions = Dictionary(previous.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
                result = result.enumerated().sorted {
                    (positions[$0.element.id] ?? .max, $0.offset) < (positions[$1.element.id] ?? .max, $1.offset)
                }.map(\.element)
            }
            // Places of hosts that aren't shown right now stay behind the node they followed.
            for (index, node) in previous.enumerated() where !rows.contains(where: { $0.contains(node.id) }) {
                let before = previous[..<index].last { node in result.contains { $0.id == node.id } }
                let position = before.flatMap { node in result.firstIndex { $0.id == node.id } }.map { $0 + 1 } ?? 0
                result.insert(node, at: position)
            }
            return result
        }

        hosts = nodes(for: rows, in: nil, pinned: false)
    }
}
