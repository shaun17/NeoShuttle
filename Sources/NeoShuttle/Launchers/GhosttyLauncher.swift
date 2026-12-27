import AppKit
import NeoShuttleCore

/// Ghostty 1.3+ AppleScript. The command is typed into the user's shell, so the shell
/// stays open after the command exits, like Terminal.
@MainActor
enum GhosttyLauncher {
    static func run(_ request: TerminalRequest) throws {
        let wasRunning = !NSRunningApplication
            .runningApplications(withBundleIdentifier: TerminalKind.ghostty.bundleIdentifier).isEmpty
        // A freshly launched Ghostty already opened a window; use it instead of adding another.
        var request = request
        if !wasRunning { request.mode = .current }
        try AppleScriptRunner.run(script(request), app: "Ghostty")
    }

    static func script(_ request: TerminalRequest) -> String {
        let newWindow = "set t to focused terminal of selected tab of (new window with configuration cfg)"
        let open: String = switch request.mode {
        case .new:
            newWindow
        case .tab:
            "set t to focused terminal of (new tab in front window with configuration cfg)"
        case .split:
            "set t to split (focused terminal of selected tab of front window) direction right with configuration cfg"
        case .current:
            "set t to focused terminal of selected tab of front window"
        }
        // Not `initial input` of the configuration: Ghostty 1.3 garbles anything but ASCII in it.
        // `input text` is a paste, so Return is sent as a separate key press.
        return [
            #"tell application "Ghostty""#,
            "activate",
            "set cfg to new surface configuration",
            "if (count of windows) is 0 then",
            newWindow,
            "else",
            open,
            "end if",
            "input text \(AppleScriptText.literal(request.command)) to t",
            #"send key "enter" to t"#,
            "end tell",
        ].joined(separator: "\n")
    }
}
