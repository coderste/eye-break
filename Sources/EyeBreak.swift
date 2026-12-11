import AppKit
import SwiftUI

@main
struct EyeBreak {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let controller = MenuBarController()
        app.delegate = controller
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(controller) {
            app.run()
        }
    }
}

@MainActor
private final class MenuBarController: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let status = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let reminder = NSMenuItem(title: "Show Break Reminder", action: nil, keyEquivalent: "")
    private let cancel = NSMenuItem(title: "Cancel Timer", action: nil, keyEquivalent: "")
    private var session = TimerSession.idle
    private var ticker: Timer?
    private var prompt: NSPanel?
    private var displayedSymbol: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.autoenablesItems = false
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())
        for minutes in TimerSession.workMinutes {
            let item = NSMenuItem(
                title: "Start \(minutes)-Minute Timer",
                action: #selector(startWork(_:)),
                keyEquivalent: ""
            )
            item.tag = minutes
            item.target = self
            menu.addItem(item)
        }
        let custom = NSMenuItem(title: "Custom Timer…", action: #selector(showCustomTimer), keyEquivalent: "")
        custom.target = self
        menu.addItem(custom)
        reminder.target = self
        reminder.action = #selector(showBreakReminder)
        menu.addItem(reminder)
        cancel.target = self
        cancel.action = #selector(stopTimer)
        menu.addItem(cancel)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Eye Break", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        statusItem.menu = menu
        refresh()
    }

    @objc private func startWork(_ sender: NSMenuItem) {
        startWork(minutes: sender.tag)
    }

    private func startWork(minutes: Int) {
        start(.init(workDuration: .seconds(minutes * 60)))
    }

    @objc private func showCustomTimer() {
        presentPrompt(title: "Custom timer", message: "Enter whole minutes and 0–59 seconds.") {
            CustomTimerForm(
                onCancel: dismissPrompt,
                onStart: { self.start(.init(workDuration: $0)) }
            )
        }
    }

    private func start(_ newSession: TimerSession) {
        dismissPrompt()
        session = newSession
        if ticker == nil {
            let timer = Timer(timeInterval: 0.25, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
            timer.tolerance = 0.05
            RunLoop.main.add(timer, forMode: .common)
            ticker = timer
        }
        refresh()
    }

    @objc private func stopTimer() {
        dismissPrompt()
        ticker?.invalidate()
        ticker = nil
        session = .idle
        refresh()
    }

    @objc private func tick() {
        let now = ContinuousClock.now
        session.update(now: now)
        switch session {
        case .breakDue, .breakFinished:
            ticker?.invalidate()
            ticker = nil
            menu.cancelTracking()
            showBreakReminder()
        default:
            break
        }
        refresh(now: now)
    }

    private func refresh(now: ContinuousClock.Instant = .now) {
        let label: String
        let symbol: String
        let showReminder: Bool
        switch session {
        case .idle:
            label = "Ready to start"
            symbol = "timer"
            showReminder = false
        case .working:
            label = "Work time remaining"
            symbol = "timer"
            showReminder = false
        case .breakDue:
            label = "Time for a break"
            symbol = "eye"
            showReminder = true
        case .resting:
            label = "Break time remaining"
            symbol = "cup.and.saucer"
            showReminder = false
        case .breakFinished:
            label = "Break complete"
            symbol = "checkmark.circle"
            showReminder = true
        }

        let countdown = session.countdown(now: now)
        let statusText = [label, countdown].compactMap { $0 }.joined(separator: " · ")
        if status.title != statusText {
            status.title = statusText
            statusItem.button?.toolTip = "Eye Break · \(statusText)"
            statusItem.button?.setAccessibilityLabel("Eye Break · \(statusText)")
        }
        let title = countdown ?? ""
        if statusItem.button?.title != title {
            statusItem.button?.attributedTitle = NSAttributedString(
                string: title, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)]
            )
        }
        if displayedSymbol != symbol {
            let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            image?.isTemplate = true
            statusItem.button?.image = image
            statusItem.button?.imagePosition = .imageLeading
            displayedSymbol = symbol
        }
        reminder.isHidden = !showReminder
        cancel.isHidden = countdown == nil
    }

    @objc private func showBreakReminder() {
        switch session {
        case .breakDue:
            presentPrompt(title: "Time to look away", message: "Look away from your screen and let your eyes rest. Choose how long you’d like to take.") {
                HStack {
                    Button("Skip", action: self.stopTimer)
                        .keyboardShortcut(.cancelAction)
                    Spacer()
                    ForEach(TimerSession.breakMinutes, id: \.self) { minutes in
                        Button("\(minutes) min") {
                            self.start(.init(breakMinutes: minutes))
                        }
                        .accessibilityLabel("Start a \(minutes)-minute break")
                    }
                }
            }
        case .breakFinished:
            presentPrompt(title: "Break complete", message: "Choose how long you’d like to work before your next break.") {
                HStack {
                    Button("Done", action: self.stopTimer)
                        .keyboardShortcut(.defaultAction)
                    Spacer()
                    ForEach(TimerSession.workMinutes, id: \.self) { minutes in
                        Button("\(minutes) min") {
                            self.startWork(minutes: minutes)
                        }
                        .accessibilityLabel("Start a \(minutes)-minute work timer")
                    }
                }
            }
        default:
            break
        }
    }

    private func presentPrompt<Actions: View>(
        title: String,
        message: String,
        @ViewBuilder actions: () -> Actions
    ) {
        dismissPrompt()
        let content = VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(message).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            actions().frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(24)
        .frame(width: 380)

        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        panel.title = "Eye Break"
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: content)
        panel.contentView = hosting
        panel.setContentSize(hosting.fittingSize)
        panel.center()
        prompt = panel
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
    }

    private func dismissPrompt() {
        prompt?.close()
        prompt = nil
    }
}

private struct CustomTimerForm: View {
    let onCancel: () -> Void
    let onStart: (Duration) -> Void

    @State private var minutes = ""
    @State private var seconds = ""
    @FocusState private var focusMinutes: Bool

    private var duration: Duration? {
        guard let minuteCount = Int32(minutes.isEmpty ? "0" : minutes), minuteCount >= 0,
              let secondCount = Int(seconds.isEmpty ? "0" : seconds), (0...59).contains(secondCount) else {
            return nil
        }
        let totalSeconds = Int(minuteCount) * 60 + secondCount
        return totalSeconds > 0 ? .seconds(totalSeconds) : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                GridRow {
                    Text("Minutes")
                    Text("Seconds")
                }
                .accessibilityHidden(true)
                GridRow {
                    TextField("Minutes", text: $minutes, prompt: Text("0"))
                        .labelsHidden()
                        .focused($focusMinutes)
                    TextField("Seconds", text: $seconds, prompt: Text("0"))
                        .labelsHidden()
                }
            }
            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Start Timer") {
                    if let duration {
                        onStart(duration)
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(duration == nil)
            }
        }
        .defaultFocus($focusMinutes, true)
    }
}
