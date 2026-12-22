import AppKit
import Sparkle

/// In-app updates through Sparkle. The feed and signing key are in Info.plist (see project.yml).
@MainActor
final class Updater: NSObject, @preconcurrency SPUStandardUserDriverDelegate {
    static let shared = Updater()

    /// The version Sparkle found in a background check, until the user has looked at it.
    /// A menu-bar app can't rely on the update window being noticed, so the menu shows it too.
    private(set) var availableVersion: String?

    private lazy var updater = SPUUpdater(
        hostBundle: .main, applicationBundle: .main,
        userDriver: UpdateUserDriver(hostBundle: .main, delegate: self), delegate: nil)

    /// Debug builds don't update, since a release would replace the build being worked on.
    /// `--debug-check-updates` runs one check there, to exercise the update windows.
    func start() {
        #if DEBUG
        guard CommandLine.arguments.contains("--debug-check-updates") else { return }
        #endif
        do {
            try updater.start()
        } catch {
            // Only a misconfigured bundle gets here; the menu item stays disabled.
            NSLog("NeoShuttle: updater did not start: \(error)")
        }
        #if DEBUG
        checkForUpdates()
        #endif
    }

    var canCheck: Bool { updater.canCheckForUpdates }

    /// Also brings an update window that is already open to the front.
    func checkForUpdates() {
        guard canCheck else { return }
        NSApp.activate()
        updater.checkForUpdates()
    }

    // Sparkle stores both of these in the app's user defaults.
    var checksAutomatically: Bool {
        get { updater.automaticallyChecksForUpdates }
        set { updater.automaticallyChecksForUpdates = newValue }
    }

    var installsAutomatically: Bool {
        get { updater.automaticallyDownloadsUpdates }
        set { updater.automaticallyDownloadsUpdates = newValue }
    }

    // MARK: SPUStandardUserDriverDelegate

    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
        if !state.userInitiated { availableVersion = update.displayVersionString }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        availableVersion = nil
    }

    func standardUserDriverWillFinishUpdateSession() {
        availableVersion = nil
    }
}

/// Sparkle's own windows, except that a check that couldn't get the feed isn't reported as a failed update.
@MainActor
private final class UpdateUserDriver: SPUStandardUserDriver {
    /// From the user asking for a check until an update turns up; download errors after that
    /// are about the update itself and keep Sparkle's message.
    private var isChecking = false

    override func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
        isChecking = true
        super.showUserInitiatedUpdateCheck(cancellation: cancellation)
    }

    override func showUpdateFound(
        with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void
    ) {
        isChecking = false
        super.showUpdateFound(with: appcastItem, state: state, reply: reply)
    }

    override func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        let error = error as NSError
        guard isChecking, let (title, detail) = Self.checkFailure(error) else {
            super.showUpdaterError(error, acknowledgement: acknowledgement)
            return
        }
        isChecking = false
        // The "no update" alert: informational, with a plain OK button.
        super.showUpdateNotFoundWithError(
            NSError(domain: error.domain, code: error.code, userInfo: [
                NSLocalizedDescriptionKey: title, NSLocalizedRecoverySuggestionErrorKey: detail,
            ]), acknowledgement: acknowledgement)
    }

    /// What to say when the feed couldn't be used; nil keeps Sparkle's message.
    private static func checkFailure(_ error: NSError) -> (title: String, detail: String)? {
        guard error.domain == SUSparkleErrorDomain else { return nil }
        switch SUError(rawValue: OSStatus(error.code)) {
        case .downloadError:
            // 404: the latest release has no feed. Sparkle gives the HTTP status only as text,
            // in the innermost of its nested errors.
            let causes = sequence(first: error) { $0.userInfo[NSUnderlyingErrorKey] as? NSError }
            if causes.contains(where: { $0.domain == SUSparkleErrorDomain && $0.localizedDescription.hasSuffix("(404)") }) {
                let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
                return (String(localized: "没有可用的更新"), String(localized: "当前版本是 NeoShuttle \(version)。"))
            }
            return (String(localized: "暂时无法检查更新"), String(localized: "请检查网络连接，稍后再试。"))
        case .appcastParseError, .appcastError, .signatureError, .validationError:
            return (String(localized: "无法验证更新信息"), String(localized: "没有安装任何内容。请稍后再试，或到 GitHub 查看最新版本。"))
        default:
            return nil
        }
    }
}
