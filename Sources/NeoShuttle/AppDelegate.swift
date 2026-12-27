import AppKit
import NeoShuttleCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let menu = NSMenu()
    private var config: ShuttleConfig?
    private let launcher = Launcher()
    private lazy var settings = SettingsWindowController(launcher: launcher)

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        // A template image, so the menu bar tints it for light, dark and highlighted states.
        let image = NSImage(named: "ShuttleMenuBar")
            ?? NSImage(systemSymbolName: "paperplane", accessibilityDescription: "NeoShuttle")
        image?.isTemplate = true
        image?.accessibilityDescription = "NeoShuttle"
        item.button?.image = image
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        statusItem = item
        NSApp.mainMenu = Self.mainMenu()
        // In-process icon lookups (the About panel's own, alerts) return the blank placeholder
        // here, so the icon is drawn from the bundle's artwork instead.
        if let icon = Self.appIcon { NSApp.applicationIconImage = icon }
        AppPreferences.disableTextSubstitutions()
        AppPreferences.applyActivationPolicy(settingsOpen: false)
        Updater.shared.start()
        #if DEBUG
        // Lets tests open the settings window the way the menu does: while another app is frontmost.
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("NeoShuttle.debug.openSettings"), object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.openSettings() }
        }
        runDebugLaunchIfRequested()
        if CommandLine.arguments.contains("--debug-about") { showAbout() }
        if CommandLine.arguments.contains("--debug-open-settings") {
            openSettings()
            let args = CommandLine.arguments
            if let index = args.firstIndex(of: "--debug-tab"), args.count > index + 1 {
                settings.store.tab = ["general": .general, "terminals": .terminals][args[index + 1]] ?? .hosts
            }
            if args.contains("--debug-select-entry") {
                // After show() has reloaded the document (reloading assigns new ids).
                DispatchQueue.main.async { [settings] in
                    // The first top-level entry in menu order.
                    settings.store.hostSelection = settings.store.document.menuOrder.arrange(settings.store.document.hosts)
                        .first { if case .entry = $0 { true } else { false } }?.id
                    if let index = args.firstIndex(of: "--debug-then-tab"), args.count > index + 1 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            settings.store.tab = args[index + 1] == "general" ? .general : .terminals
                        }
                    }
                }
            }
            if args.contains("--debug-add-terminal") { settings.store.addTerminal() }
            if args.contains("--debug-tab-focus") {
                // Press Tab repeatedly and report every text field that receives focus.
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [settings] in
                    guard let window = settings.window else { return }
                    var seen: [String] = []
                    for _ in 0..<40 {
                        window.selectNextKeyView(nil)
                        if let field = window.firstResponder as? NSTextView, let owner = field.delegate as? NSTextField {
                            seen.append("field[\(owner.placeholderString ?? owner.stringValue)] editable=\(field.isEditable)")
                        } else if let text = window.firstResponder as? NSTextView {
                            seen.append("\(type(of: text)) editable=\(text.isEditable) visible=\(text.alphaValue > 0 && !text.isHiddenOrHasHiddenAncestor)")
                        } else if let control = window.firstResponder as? NSControl {
                            seen.append("\(type(of: control)) enabled=\(control.isEnabled)")
                        } else if let view = window.firstResponder as? NSView {
                            seen.append(String(describing: type(of: view)))
                        }
                    }
                    print(Array(NSOrderedSet(array: seen)).map { "\($0)" }.joined(separator: "\n"))
                    fflush(stdout)
                }
            }
            if args.contains("--debug-time-tabs") {
                // Switch tabs and force layout + drawing synchronously, so each switch's full cost is measured.
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [settings] in
                    guard let view = settings.window?.contentView else { return }
                    let clock = ContinuousClock()
                    var lines: [String] = []
                    for round in 0..<3 {
                        for tab in [SettingsTab.general, .terminals, .hosts] {
                            let elapsed = clock.measure {
                                settings.store.tab = tab
                                view.layoutSubtreeIfNeeded()
                                view.displayIfNeeded()
                            }
                            lines.append("round \(round) -> \(tab): \(elapsed.formatted(.units(allowed: [.milliseconds], fractionalPart: .show(length: 1))))")
                        }
                    }
                    print(lines.joined(separator: "\n"))
                    fflush(stdout)
                }
            }
            if let index = args.firstIndex(of: "--debug-window-height"), args.count > index + 1,
               let height = Double(args[index + 1]), let window = settings.window {
                // Screenshot sizing only: applied after show() (which resets oversized frames)
                // and never saved as the remembered size.
                DispatchQueue.main.async {
                    window.setFrameAutosaveName("")
                    window.setFrame(NSRect(x: window.frame.minX, y: 40, width: window.frame.width, height: height), display: true)
                }
            }
            if let index = args.firstIndex(of: "--debug-select-ssh"), args.count > index + 1 {
                settings.store.hostSelection = settings.store.visibleSSHHosts.first { $0.host.alias == args[index + 1] }?.id
            }
            if args.contains("--debug-save-test") {
                // Edit through the same store calls the UI uses, save, then quit.
                // Never against the real config: it must point at a scratch file.
                guard ProcessInfo.processInfo.environment["NEOSHUTTLE_CONFIG"] != nil else {
                    print("debug-save-test refused: set NEOSHUTTLE_CONFIG to a scratch file")
                    NSApp.terminate(nil)
                    return
                }
                let store = settings.store
                store.addGroup()
                store.addEntry()
                if let id = store.hostSelection, let entry = store.entry(id) {
                    entry.wrappedValue.menuName.title = "GUI 新条目"
                    entry.wrappedValue.command = "echo saved"
                    entry.wrappedValue.mode = "split"
                }
                store.document.setString("terminal", "Ghostty")
                // Same path as the Save button.
                let ok = store.save()
                if ok { store.closeWindow?() }
                print("debug-save-test saved=\(ok) windowVisible=\(settings.window?.isVisible == true)")
                NSApp.terminate(nil)
            }
        }
        #endif
    }

    /// Quitting, including the relaunch that installs an update, must not drop unsaved edits.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Looked up rather than read from `settings`, which would create the window just to quit.
        let open = sender.windows.lazy.compactMap { $0.windowController as? SettingsWindowController }.first
        return open?.confirmUnsavedChanges() ?? true ? .terminateNow : .terminateCancel
    }

    // Rebuilt on every open, so edits to the config show up without a reload command.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        do {
            let loaded = try ConfigStore.load()
            config = loaded
            for warning in loaded.warnings {
                menu.addItem(disabledItem("⚠️ " + warning))
            }
            if !loaded.warnings.isEmpty { menu.addItem(.separator()) }
            add(loaded.menu, to: menu)
            if loaded.menu.isEmpty {
                menu.addItem(disabledItem(String(localized: "配置中没有条目")))
            }
        } catch {
            config = nil
            menu.addItem(disabledItem(String(localized: "无法读取配置")))
            menu.addItem(disabledItem(error.localizedDescription))
        }

        menu.addItem(.separator())
        menu.addItem(actionItem(String(localized: "设置…"), #selector(openSettings), key: ","))
        menu.addItem(actionItem(String(localized: "编辑配置文件…"), #selector(editConfig)))
        let login = actionItem(String(localized: "登录时启动"), #selector(toggleLoginItem))
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        let update = actionItem(
            Updater.shared.availableVersion.map { String(localized: "更新到 \($0)…") } ?? String(localized: "检查更新…"),
            #selector(checkForUpdates))
        update.isEnabled = Updater.shared.canCheck
        menu.addItem(update)
        menu.addItem(actionItem(String(localized: "退出 NeoShuttle"), #selector(quit), key: "q"))
    }

    private func add(_ nodes: [MenuNode], to menu: NSMenu) {
        for (index, node) in nodes.enumerated() {
            let item = NSMenuItem(title: node.title, action: nil, keyEquivalent: "")
            switch node.kind {
            case .host(let host):
                item.action = #selector(openHost(_:))
                item.target = self
                item.representedObject = HostBox(host)
            case .group(let children):
                let submenu = NSMenu(title: node.title)
                submenu.autoenablesItems = false
                add(children, to: submenu)
                item.submenu = submenu
            }
            menu.addItem(item)
            // After the last item there is nothing to separate.
            if node.separatorAfter, index < nodes.count - 1 { menu.addItem(.separator()) }
        }
    }

    @objc private func openHost(_ sender: NSMenuItem) {
        guard let host = (sender.representedObject as? HostBox)?.host, let config else { return }
        launcher.launch(host, config: config)
    }

    /// Not `openSettings` to AppKit, which gives menu items with that action a gear icon.
    /// It would be the only icon in the menu.
    @objc(showMenuEditor) private func openSettings() {
        // Wait for the status menu to finish closing before taking focus.
        DispatchQueue.main.async { self.settings.show() }
    }

    /// Clicking the Dock icon while the settings window is open brings it back.
    /// Clicking the Dock icon (shown while settings are open, or always if enabled) opens settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openSettings() }
        return true
    }

    /// Menu-bar apps get no main menu, and without an Edit menu text fields lose
    /// ⌘C / ⌘V / ⌘Z. It is never visible while NeoShuttle runs as an accessory,
    /// and becomes the real menu bar while the settings window gives the app a Dock icon.
    private static func mainMenu() -> NSMenu {
        let main = NSMenu()
        func submenu(_ title: String, _ items: [NSMenuItem]) {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            let menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            item.submenu = menu
            main.addItem(item)
        }
        func item(_ title: String, _ action: Selector, _ key: String, _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = modifiers
            return item
        }
        submenu("NeoShuttle", [
            // Sent up the responder chain to the app delegate, so the About panel shows the project link.
            item(String(localized: "关于 NeoShuttle"), #selector(AppDelegate.showAbout), ""),
            item(String(localized: "检查更新…"), #selector(AppDelegate.checkForUpdates), ""),
            .separator(),
            item(String(localized: "隐藏 NeoShuttle"), #selector(NSApplication.hide(_:)), "h"),
            .separator(),
            item(String(localized: "退出 NeoShuttle"), #selector(NSApplication.terminate(_:)), "q"),
        ])
        submenu(String(localized: "编辑"), [
            item(String(localized: "撤销"), Selector(("undo:")), "z"),
            item(String(localized: "重做"), Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item(String(localized: "剪切"), #selector(NSText.cut(_:)), "x"),
            item(String(localized: "拷贝"), #selector(NSText.copy(_:)), "c"),
            item(String(localized: "粘贴"), #selector(NSText.paste(_:)), "v"),
            item(String(localized: "全选"), #selector(NSText.selectAll(_:)), "a"),
        ])
        submenu(String(localized: "窗口"), [
            item(String(localized: "关闭"), #selector(NSWindow.performClose(_:)), "w"),
            item(String(localized: "最小化"), #selector(NSWindow.performMiniaturize(_:)), "m"),
        ])
        return main
    }

    @objc private func editConfig() {
        let url = ConfigStore.configURL
        try? ConfigStore.createDefaultIfMissing(at: url)
        let editor = config?.editor ?? "default"
        if editor == "default" {
            NSWorkspace.shared.open(url)
            return
        }
        // An app name or bundle id ("Cursor", "Zed", "com.microsoft.VSCode") opens there;
        // anything else is a terminal editor command such as vi or nano.
        if let app = AppLocator.find(named: editor) {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            Task {
                do {
                    _ = try await NSWorkspace.shared.open([url], withApplicationAt: app, configuration: configuration)
                } catch {
                    Launcher.present(error)
                }
            }
            return
        }
        let request = TerminalRequest(
            terminal: config?.terminal ?? .builtin(.terminal),
            command: "\(editor) \(ShellQuote.quote(url.path))",
            mode: .new,
            theme: config?.defaultTheme,
            title: ".shuttle.json"
        )
        launcher.launch(.run(request))
    }

    @objc private func toggleLoginItem() {
        do {
            try LoginItem.setEnabled(!LoginItem.isEnabled)
        } catch {
            Launcher.present(error)
        }
    }

    static let projectURL = URL(string: "https://github.com/shaun17/NeoShuttle")!

    /// The full-bleed artwork from the asset catalog, inset to Apple's icon grid (an 824 px
    /// body on a 1024 canvas) and clipped to rounded corners, the way Finder masks it.
    /// Drawn on demand, so it stays sharp at whatever size it's shown.
    static let appIcon: NSImage? = {
        guard let artwork = NSImage(named: "AppIcon") else { return nil }
        return NSImage(size: NSSize(width: 128, height: 128), flipped: false) { rect in
            let body = rect.insetBy(dx: rect.width * 100 / 1024, dy: rect.height * 100 / 1024)
            let radius = body.width * 0.225
            NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius).addClip()
            artwork.draw(in: body)
            return true
        }
    }()

    /// The standard About panel, with a clickable link to the project in the credits area.
    @objc func showAbout() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: paragraph,
        ]
        let credits = NSMutableAttributedString(string: String(localized: "菜单栏快捷命令工具，原生重写自 Shuttle\n"), attributes: base)
        var link = base
        link[.link] = Self.projectURL
        credits.append(NSAttributedString(string: Self.projectURL.absoluteString.replacingOccurrences(of: "https://", with: ""), attributes: link))
        NSApp.activate()
        var options: [NSApplication.AboutPanelOptionKey: Any] = [.credits: credits]
        // Passed explicitly: the panel's own lookup returns the blank placeholder in this process.
        if let icon = Self.appIcon { options[.applicationIcon] = icon }
        NSApp.orderFrontStandardAboutPanel(options: options)
    }

    @objc func checkForUpdates() {
        // Wait for the status menu to finish closing before taking focus.
        DispatchQueue.main.async { Updater.shared.checkForUpdates() }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func actionItem(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func disabledItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    #if DEBUG
    /// `open NeoShuttle.app --args --debug-launch <terminal> <mode> <command>`
    /// exercises a launcher without clicking the menu.
    private func runDebugLaunchIfRequested() {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "--debug-launch"), args.count > index + 3,
              let mode = OpenMode(configValue: args[index + 2])
        else { return }
        // `custom:<launch template>` exercises the custom_terminals path.
        let name = args[index + 1]
        let terminal: TerminalTarget
        if name.hasPrefix("custom:") {
            terminal = .custom(CustomTerminal(name: "debug", method: .launch(template: String(name.dropFirst(7)))))
        } else if let kind = TerminalKind(configValue: name) {
            terminal = .builtin(kind)
        } else {
            return
        }
        let request = TerminalRequest(
            terminal: terminal, command: args[index + 3], mode: mode, theme: nil, title: "NeoShuttle debug")
        launcher.launch(.run(request))
    }
    #endif
}

/// NSMenuItem.representedObject wants a class.
private final class HostBox {
    let host: HostEntry
    init(_ host: HostEntry) { self.host = host }
}
