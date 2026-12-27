import AppKit
import SwiftUI
import NeoShuttleCore

/// Asks for a command's `{input:…}` values before it runs.
///
/// A non-activating panel takes the keyboard without activating NeoShuttle, which macOS may
/// refuse to a menu-bar app, and cancelling leaves the user in the app they were in.
@MainActor
final class InputPanelController {
    private var panel: NSPanel?

    func ask(_ template: CommandTemplate, title: String, run: @escaping (String) -> Void) {
        // One question at a time: a newer one replaces a panel left open.
        panel?.close()
        // The mask has to be passed here; set later, .nonactivatingPanel has no effect.
        let panel = NSPanel(contentRect: .zero, styleMask: [.titled, .closable, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.contentViewController = NSHostingController(rootView: InputForm(
            template: template,
            cancel: { [weak self] in self?.close() },
            run: { [weak self, weak panel] command in
                // Return and a click can both arrive; the command must only run once.
                guard let self, let panel, panel === self.panel else { return }
                close()
                run(command)
            }
        ))
        panel.title = title
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.center()
        panel.makeKeyAndOrderFront(nil)
        self.panel = panel
    }

    private func close() {
        panel?.close()
        panel = nil
    }
}

private struct InputForm: View {
    let template: CommandTemplate
    let cancel: () -> Void
    let run: (String) -> Void

    @State private var values: [String: String]
    @FocusState private var focus: String?

    init(template: CommandTemplate, cancel: @escaping () -> Void, run: @escaping (String) -> Void) {
        self.template = template
        self.cancel = cancel
        self.run = run
        _values = State(initialValue: Dictionary(uniqueKeysWithValues: template.inputs.map { ($0.label, $0.defaultValue) }))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Form {
                ForEach(template.inputs) { input in
                    TextField(input.label, text: value(input.label))
                        .focused($focus, equals: input.label)
                }
            }
            // A focused text field keeps Return from reaching the default button.
            .onSubmit(submit)
            // Exactly what will run, quoting included.
            Text(template.filled(with: values))
                .font(.system(.callout, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(4)
                .truncationMode(.middle)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("取消", action: cancel)
                    .keyboardShortcut(.cancelAction)
                Button("运行", action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(firstBlank != nil)
            }
        }
        .padding(20)
        .frame(width: 420)
        .onAppear { focus = firstBlank ?? template.inputs.first?.label }
    }

    private func submit() {
        if let firstBlank {
            focus = firstBlank
        } else {
            run(template.filled(with: values))
        }
    }

    private var firstBlank: String? {
        template.inputs.first { CommandTemplate.isBlank(values[$0.label] ?? "") }?.label
    }

    private func value(_ label: String) -> Binding<String> {
        Binding(get: { values[label] ?? "" }, set: { values[label] = $0 })
    }
}
