import AppKit
import G102Kit
import IOKit.hid
import ServiceManagement

@MainActor
final class LightingController: ObservableObject {
    static let shared = LightingController()

    @Published var state: LightingState {
        didSet {
            guard state != oldValue else { return }
            store.current = state
            writer.submit(state)
        }
    }
    @Published private(set) var presets: [Preset]
    @Published var presetName = ""
    /// Zone whose color the palette edits (Zones mode, unlinked).
    @Published var selectedZone = 0
    private let colorPanel = ColorPanelBridge()
    @Published private(set) var connected = false
    @Published private(set) var permissionNeeded = false
    @Published private(set) var gHubRunning = false
    @Published private(set) var lastError: String?
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled {
        didSet {
            guard launchAtLogin != oldValue else { return }
            do {
                if launchAtLogin { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                lastError = "Launch at login: \(error.localizedDescription)"
                launchAtLogin = SMAppService.mainApp.status == .enabled
            }
        }
    }

    private let store = PresetStore()
    private let monitor = G102Monitor()
    private var writer: Coalescer<LightingState>!
    private var applying = false
    private var queued: LightingState?

    private init() {
        state = store.current
        presets = store.presets
        writer = Coalescer(interval: 0.05) { [weak self] s in
            MainActor.assumeIsolated { self?.apply(s) }
        }

        if IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) != kIOHIDAccessTypeGranted {
            permissionNeeded = !IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        }
        monitor.onConnect = { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.connected = true
                self.permissionNeeded = false
                self.lastError = nil
                self.apply(self.state)
            }
        }
        monitor.onDisconnect = { [weak self] in
            MainActor.assumeIsolated {
                self?.connected = false
                self?.lastError = nil
            }
        }
        monitor.onOpenFailed = { [weak self] code in
            MainActor.assumeIsolated {
                if code == G102Monitor.notPermitted { self?.permissionNeeded = true }
                else { self?.lastError = String(format: "Could not open mouse (0x%08X)", code) }
            }
        }
        monitor.start()

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                MainActor.assumeIsolated { self?.reapply() }
            }
        }
        checkGHub()
        Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkGHub() }
        }
    }

    var isOff: Bool { state.mode == .off }

    /// Zone the palette currently edits; 0 whenever all zones share one color.
    var editingZone: Int { state.mode == .custom && !state.linkZones ? selectedZone : 0 }

    /// Sets the color of the zone being edited (or every zone when they share one color).
    func setColor(_ rgb: RGB) {
        var s = state
        while s.zoneColors.count < EffectEncoder.ledCount { s.zoneColors.append(s.zoneColors.first ?? rgb) }
        if s.mode == .custom && !s.linkZones {
            s.zoneColors[min(selectedZone, EffectEncoder.ledCount - 1)] = rgb
        } else {
            s.zoneColors = Array(repeating: rgb, count: EffectEncoder.ledCount)
        }
        state = s
    }

    func openColorPanel() {
        colorPanel.open(with: state.color(forZone: editingZone)) { [weak self] rgb in
            MainActor.assumeIsolated { self?.setColor(rgb) }
        }
    }

    func setOff(_ off: Bool) {
        store.current = state
        store.setOff(off)
        state = store.current
    }

    func reapply() { apply(state) }

    func savePreset(named name: String) {
        store.current = state
        store.save(name: name)
        presets = store.presets
    }

    func applyPreset(_ id: UUID) {
        store.apply(id)
        state = store.current
    }

    func deletePreset(_ id: UUID) {
        store.delete(id)
        presets = store.presets
    }

    func openInputMonitoringSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    }

    func relaunch() {
        let path = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 1; open \"\(path)\""]
        try? task.run()
        NSApp.terminate(nil)
    }

    private func apply(_ s: LightingState) {
        // HID requests pump the run loop while waiting for replies; never nest writes.
        guard !applying else { queued = s; return }
        guard let session = monitor.session else { return }
        applying = true
        defer {
            applying = false
            if let next = queued { queued = nil; apply(next) }
        }
        do {
            try session.apply(s)
            connected = true
            lastError = nil
        } catch G102Error.notConnected {
            connected = false
        } catch {
            lastError = "\(error)"
        }
    }

    private func checkGHub() {
        gHubRunning = NSWorkspace.shared.runningApplications.contains {
            ($0.bundleIdentifier ?? "").hasPrefix("com.logi.ghub") || $0.localizedName == "lghub"
        }
    }
}
