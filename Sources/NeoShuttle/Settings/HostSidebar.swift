import AppKit
import SwiftUI
import NeoShuttleCore

/// The settings window's tree of items. An NSOutlineView, because SwiftUI's OutlineGroup
/// can't be reordered by dragging.
struct HostSidebar: NSViewRepresentable {
    static let rowHeight: CGFloat = 32
    /// What a separator adds below its row.
    static let separatorHeight: CGFloat = 9

    let rows: [HostRow]
    let store: ConfigEditorStore
    let label: (HostRow) -> AnyView

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let outline = SidebarOutlineView()
        let column = NSTableColumn()
        outline.addTableColumn(column)
        outline.outlineTableColumn = column
        outline.headerView = nil
        outline.style = .sourceList
        outline.rowHeight = Self.rowHeight
        outline.dataSource = context.coordinator
        outline.delegate = context.coordinator
        outline.registerForDraggedTypes([Coordinator.pasteboardType])
        context.coordinator.outline = outline

        let scroll = NSScrollView()
        scroll.documentView = outline
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        // Read here so SwiftUI updates the view when the selection changes.
        context.coordinator.update(self, selection: store.hostSelection)
    }

    /// NSOutlineView keeps rows expanded by item identity, so nodes outlive reloads.
    final class Node: NSObject {
        let id: UUID
        fileprivate(set) var row: HostRow
        fileprivate(set) var children: [Node] = []
        fileprivate(set) weak var parent: Node?

        fileprivate init(row: HostRow) {
            id = row.id
            self.row = row
        }

        /// True for `node` itself, too.
        fileprivate func isInside(_ node: Node) -> Bool {
            self === node || parent?.isInside(node) == true
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
        static let pasteboardType = NSPasteboard.PasteboardType("neoshuttle.menu-item")

        weak var outline: NSOutlineView?
        private var view: HostSidebar
        private var rows: [HostRow] = []
        private var roots: [Node] = []
        private var nodes: [UUID: Node] = [:]
        /// The selection last shown or picked here; a different one came from outside and gets revealed.
        private var shownSelection: UUID?
        private var isUpdating = false

        init(_ view: HostSidebar) { self.view = view }

        // MARK: Updating

        func update(_ view: HostSidebar, selection: UUID?) {
            self.view = view
            guard let outline else { return }
            isUpdating = true
            defer { isUpdating = false }

            let reloads = view.rows != rows
            if reloads {
                rows = view.rows
                var kept: [UUID: Node] = [:]
                roots = build(rows, parent: nil, kept: &kept)
                nodes = kept
                outline.reloadData()
            }
            guard reloads || selection != shownSelection else { return }
            let node = selection.flatMap { nodes[$0] }
            if selection != shownSelection { reveal(node, in: outline) }
            shownSelection = selection
            let index = node.map(outline.row(forItem:)) ?? -1
            outline.selectRowIndexes(index < 0 ? [] : [index], byExtendingSelection: false)
        }

        private func build(_ rows: [HostRow], parent: Node?, kept: inout [UUID: Node]) -> [Node] {
            rows.map { row in
                let node = nodes[row.id] ?? Node(row: row)
                node.row = row
                node.parent = parent
                kept[row.id] = node
                node.children = build(row.children ?? [], parent: node, kept: &kept)
                return node
            }
        }

        private func reveal(_ node: Node?, in outline: NSOutlineView) {
            var ancestors: [Node] = []
            while let parent = (ancestors.last ?? node)?.parent { ancestors.append(parent) }
            for ancestor in ancestors.reversed() { outline.expandItem(ancestor) }
            if let node { outline.scrollRowToVisible(outline.row(forItem: node)) }
        }

        // MARK: Rows

        private func children(of item: Any?) -> [Node] { (item as? Node)?.children ?? roots }

        func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
            children(of: item).count
        }

        func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
            children(of: item)[index]
        }

        func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
            (item as? Node)?.row.isGroup == true
        }

        func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
            guard let node = item as? Node else { return nil }
            let cell = outlineView.makeView(withIdentifier: HostCell.identifier, owner: nil) as? HostCell ?? HostCell()
            cell.label = view.label(node.row)
            return cell
        }

        func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> CGFloat {
            HostSidebar.rowHeight + ((item as? Node)?.row.separatorAfter == true ? HostSidebar.separatorHeight : 0)
        }

        func outlineView(_ outlineView: NSOutlineView, rowViewForItem item: Any) -> NSTableRowView? { HostRowView() }

        func outlineViewSelectionDidChange(_ notification: Notification) {
            guard !isUpdating, let outline else { return }
            let node = outline.item(atRow: outline.selectedRow) as? Node
            // Collapsing a group deselects the row inside it; keep showing its details.
            if node == nil, let shown = shownSelection.flatMap({ nodes[$0] }), outline.row(forItem: shown) < 0 { return }
            shownSelection = node?.id
            view.store.hostSelection = node?.id
        }

        // MARK: Dragging

        func outlineView(_ outlineView: NSOutlineView, pasteboardWriterForItem item: Any) -> NSPasteboardWriting? {
            guard let node = item as? Node else { return nil }
            let pasteboardItem = NSPasteboardItem()
            pasteboardItem.setString(node.id.uuidString, forType: Self.pasteboardType)
            return pasteboardItem
        }

        func outlineView(_ outlineView: NSOutlineView, validateDrop info: NSDraggingInfo,
                         proposedItem item: Any?, proposedChildIndex index: Int) -> NSDragOperation {
            guard let drop = drop(info, on: item as? Node, at: index) else { return [] }
            outlineView.setDropItem(drop.group, dropChildIndex: drop.row)
            return .move
        }

        func outlineView(_ outlineView: NSOutlineView, acceptDrop info: NSDraggingInfo, item: Any?, childIndex index: Int) -> Bool {
            guard let drop = drop(info, on: item as? Node, at: index) else { return false }
            shownSelection = nil // Reveals the item if it went into a collapsed group.
            let isOnGroup = drop.row == NSOutlineViewDropOnItemIndex
            view.store.move(drop.id, into: drop.group?.id, at: isOnGroup ? nil : drop.row)
            view.store.hostSelection = drop.id
            return true
        }

        private struct Drop {
            var id: UUID
            var group: Node?
            /// A position among the group's rows, or NSOutlineViewDropOnItemIndex.
            var row: Int
        }

        /// nil when the drop isn't allowed or wouldn't change anything.
        private func drop(_ info: NSDraggingInfo, on item: Node?, at proposed: Int) -> Drop? {
            guard let outline, info.draggingSource as? NSOutlineView === outline,
                  let id = info.draggingPasteboard.string(forType: Self.pasteboardType).flatMap(UUID.init),
                  let dragged = nodes[id]
            else { return nil }

            var group = item
            var row = proposed
            if proposed == NSOutlineViewDropOnItemIndex {
                if let item, item.row.isGroup {
                    guard dragged.parent !== item, !item.isInside(dragged) else { return nil }
                    return Drop(id: id, group: item, row: proposed)
                }
                if let item {
                    // Only groups hold items; on any other row, the nearer edge counts.
                    group = item.parent
                    let frame = outline.rect(ofRow: outline.row(forItem: item))
                    let isBelow = outline.convert(info.draggingLocation, from: nil).y > frame.midY
                    row = (children(of: group).firstIndex(of: item) ?? 0) + (isBelow ? 1 : 0)
                } else {
                    row = roots.count
                }
            }
            if let group, group.isInside(dragged) { return nil }
            if dragged.parent === group, let current = children(of: group).firstIndex(of: dragged),
               row == current || row == current + 1 { return nil }
            return Drop(id: id, group: group, row: row)
        }
    }
}

private final class SidebarOutlineView: NSOutlineView {
    /// Keeps the disclosure triangle beside the label in rows that have a separator below.
    override func frameOfOutlineCell(atRow row: Int) -> NSRect {
        var frame = super.frameOfOutlineCell(atRow: row)
        frame.origin.y = rect(ofRow: row).minY + (HostSidebar.rowHeight - frame.height) / 2
        return frame
    }
}

private final class HostRowView: NSTableRowView {
    override var isSelected: Bool {
        didSet { subviews.lazy.compactMap { $0 as? HostCell }.first?.render() }
    }
}

/// A SwiftUI label in a table cell, drawn like a row of a SwiftUI sidebar list.
private final class HostCell: NSTableCellView {
    static let identifier = NSUserInterfaceItemIdentifier("host")

    var label = AnyView(EmptyView()) { didSet { render() } }
    private let hosting = NSHostingView(rootView: AnyView(EmptyView()))

    init() {
        super.init(frame: .zero)
        identifier = Self.identifier
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]
        hosting.frame = bounds
        addSubview(hosting)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var backgroundStyle: NSView.BackgroundStyle { didSet { render() } }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        render()
    }

    func render() {
        let isSelected = (superview as? NSTableRowView)?.isSelected == true
        let isEmphasized = backgroundStyle == .emphasized
        hosting.rootView = AnyView(label
            .labelStyle(SidebarLabelStyle(isSelected: isSelected, isEmphasized: isEmphasized))
            .foregroundStyle(isEmphasized ? AnyShapeStyle(.white) : AnyShapeStyle(.foreground))
            .frame(maxWidth: .infinity, maxHeight: .infinity))
    }

    /// The default implementation only draws `textField` and `imageView`, which this cell doesn't use.
    override var draggingImageComponents: [NSDraggingImageComponent] {
        guard let image = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { return [] }
        hosting.cacheDisplay(in: hosting.bounds, to: image)
        let component = NSDraggingImageComponent(key: .icon)
        component.contents = image.cgImage
        component.frame = bounds
        return [component]
    }
}

/// The large tinted icon SwiftUI gives labels in a sidebar list, which it only does inside a List.
private struct SidebarLabelStyle: LabelStyle {
    let isSelected: Bool
    let isEmphasized: Bool
    @Environment(\.controlActiveState) private var activeState

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
                .imageScale(.large)
                .fontWeight(.medium)
                .foregroundStyle(iconStyle)
                .frame(width: 26)
            configuration.title
                .fontWeight(isSelected ? .semibold : nil)
        }
    }

    private var iconStyle: AnyShapeStyle {
        if isEmphasized { return AnyShapeStyle(.white) }
        return activeState == .inactive ? AnyShapeStyle(Color(nsColor: .tertiaryLabelColor)) : AnyShapeStyle(Color(nsColor: .controlAccentColor))
    }
}
