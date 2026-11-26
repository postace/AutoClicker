import SwiftUI
import AppKit
import ApplicationServices

@main
struct AutoClickerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup("AutoClicker") {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@MainActor
final class AutoClickerManager: ObservableObject {
    @Published var isRunning = false
    @Published var intervalMs: Double = 100
    @Published var isRightClick = false
    @Published var clickCount = 0
    @Published var hasPermission = false

    private var timer: DispatchSourceTimer?
    private var globalMonitor: Any?
    private var localMonitor: Any?

    init() {
        checkPermission(prompt: false)
        setupHotkeys()
    }

    func checkPermission(prompt: Bool) {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: prompt] as CFDictionary
        hasPermission = AXIsProcessTrustedWithOptions(options)
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func toggle() {
        isRunning ? stop() : start()
    }

    func start() {
        checkPermission(prompt: true)
        guard hasPermission, !isRunning else { return }

        isRunning = true
        let rightClick = isRightClick
        let interval = max(10, intervalMs) / 1000.0

        let queue = DispatchQueue.global(qos: .userInteractive)
        let newTimer = DispatchSource.makeTimerSource(queue: queue)
        newTimer.schedule(deadline: .now(), repeating: interval)
        newTimer.setEventHandler { [weak self] in
            Self.performClick(isRightClick: rightClick)
            Task { @MainActor in
                self?.clickCount += 1
            }
        }
        timer = newTimer
        newTimer.resume()
    }

    func stop() {
        timer?.cancel()
        timer = nil
        isRunning = false
    }

    func resetCount() {
        clickCount = 0
    }

    private nonisolated static func performClick(isRightClick: Bool) {
        guard let location = CGEvent(source: nil)?.location else { return }

        let downType: CGEventType = isRightClick ? .rightMouseDown : .leftMouseDown
        let upType: CGEventType = isRightClick ? .rightMouseUp : .leftMouseUp
        let button: CGMouseButton = isRightClick ? .right : .left

        let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: downType,
            mouseCursorPosition: location,
            mouseButton: button
        )
        let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: upType,
            mouseCursorPosition: location,
            mouseButton: button
        )

        mouseDown?.post(tap: .cghidEventTap)
        mouseUp?.post(tap: .cghidEventTap)
    }

    private func setupHotkeys() {
        let handleKey: (NSEvent) -> Bool = { [weak self] event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let isToggleShortcut = flags == [.control, .shift] &&
                event.charactersIgnoringModifiers?.lowercased() == "s"

            if isToggleShortcut {
                Task { @MainActor in
                    self?.toggle()
                }
                return true
            }
            return false
        }

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            _ = handleKey(event)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handleKey(event) ? nil : event
        }
    }
}

struct ContentView: View {
    @StateObject private var manager = AutoClickerManager()

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Circle()
                    .fill(manager.isRunning ? Color.green : Color.gray)
                    .frame(width: 10, height: 10)
                Text(manager.isRunning ? "Đang chạy" : "Đã dừng")
                    .font(.headline)
                Spacer()
                Text("\(manager.clickCount) clicks")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            if !manager.hasPermission {
                HStack {
                    Text("Chưa có quyền Trợ năng")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Spacer()
                    Button("Mở Cài đặt") {
                        manager.openAccessibilitySettings()
                    }
                    .controlSize(.small)
                }
                .padding(8)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Chu kỳ click:")
                    Spacer()
                    Text("\(Int(manager.intervalMs)) ms")
                        .monospacedDigit()
                        .bold()
                }
                Slider(value: $manager.intervalMs, in: 10...2000, step: 10)
                    .disabled(manager.isRunning)
            }

            Picker("Nút chuột", selection: $manager.isRightClick) {
                Text("Chuột trái").tag(false)
                Text("Chuột phải").tag(true)
            }
            .pickerStyle(.segmented)
            .disabled(manager.isRunning)

            HStack(spacing: 8) {
                Button(action: manager.toggle) {
                    Text(manager.isRunning ? "Dừng (⌃⇧S)" : "Bắt đầu (⌃⇧S)")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(manager.isRunning ? .red : .accentColor)
                .controlSize(.large)

                Button("Reset") {
                    manager.resetCount()
                }
                .controlSize(.large)
                .disabled(manager.clickCount == 0)
            }
        }
        .padding(16)
        .frame(width: 300)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            manager.checkPermission(prompt: false)
        }
    }
}
