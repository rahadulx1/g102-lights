import SwiftUI
import G102Kit

struct PopoverView: View {
    @EnvironmentObject var c: LightingController

    private static let modes: [(Mode, String)] = [
        (.solid, "Solid"), (.breathing, "Breathe"), (.cycle, "Cycle"), (.wave, "Wave"), (.custom, "Zones"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if c.permissionNeeded { permissionBox }
            if c.gHubRunning {
                Label("G HUB is running and may override lighting", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption).foregroundStyle(.orange)
            }
            if let err = c.lastError {
                Text(err).font(.caption).foregroundStyle(.red)
            }
            Divider()
            Group {
                Picker("Mode", selection: modeBinding) {
                    ForEach(Self.modes, id: \.0) { Text($0.1).tag($0.0) }
                }
                .pickerStyle(.segmented).labelsHidden()
                colors
                if [.breathing, .cycle, .wave].contains(c.state.mode) {
                    slider("Speed", value: $c.state.speed, icon: "hare")
                }
                slider("Brightness", value: $c.state.brightness, icon: "sun.max")
            }
            .disabled(c.isOff)
            .opacity(c.isOff ? 0.45 : 1)
            Divider()
            presetsSection
            Divider()
            Toggle("Launch at login", isOn: $c.launchAtLogin)
            HStack {
                Button("Re-apply") { c.reapply() }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("G102 Lights").font(.headline)
                HStack(spacing: 4) {
                    Circle().fill(c.connected ? .green : .secondary).frame(width: 7, height: 7)
                    Text(c.connected ? "Mouse connected" : "Mouse not connected")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Toggle("Lights", isOn: Binding(get: { !c.isOff }, set: { c.setOff(!$0) }))
                .toggleStyle(.switch).labelsHidden()
        }
    }

    private var permissionBox: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("macOS needs Input Monitoring permission for G102 Lights to talk to the mouse.")
                .font(.caption)
            HStack {
                Button("Open Settings") { c.openInputMonitoringSettings() }
                Button("Relaunch") { c.relaunch() }
            }
        }
        .padding(8)
        .background(.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
    }

    @ViewBuilder private var colors: some View {
        switch c.state.mode {
        case .solid, .breathing:
            ColorPicker("Color", selection: colorBinding(0), supportsOpacity: false)
        case .custom:
            Toggle("Link zones", isOn: $c.state.linkZones)
            if c.state.linkZones {
                ColorPicker("All zones", selection: colorBinding(0), supportsOpacity: false)
            } else {
                HStack {
                    ForEach(0..<EffectEncoder.ledCount, id: \.self) { i in
                        ColorPicker("Zone \(i + 1)", selection: colorBinding(i), supportsOpacity: false)
                    }
                }
            }
        default:
            EmptyView()
        }
    }

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Presets").font(.subheadline.weight(.semibold))
            ForEach(c.presets) { p in
                HStack {
                    Button(p.name) { c.applyPreset(p.id) }.buttonStyle(.link)
                    Spacer()
                    Button { c.deletePreset(p.id) } label: { Image(systemName: "trash") }
                        .buttonStyle(.borderless).help("Delete \(p.name)")
                }
            }
            HStack {
                TextField("Preset name", text: $c.presetName).textFieldStyle(.roundedBorder)
                    .onSubmit(save)
                Button("Save", action: save)
            }
        }
    }

    private func save() {
        c.savePreset(named: c.presetName)
        c.presetName = ""
    }

    private func slider(_ title: String, value: Binding<Double>, icon: String) -> some View {
        HStack {
            Image(systemName: icon).frame(width: 18).foregroundStyle(.secondary).help(title)
            Slider(value: value, in: 0...1)
        }
    }

    private var modeBinding: Binding<Mode> {
        Binding(get: { c.state.mode == .off ? .solid : c.state.mode }, set: { c.state.mode = $0 })
    }

    private func colorBinding(_ zone: Int) -> Binding<Color> {
        Binding(
            get: {
                let rgb = c.state.color(forZone: zone)
                return Color(.sRGB, red: Double(rgb.r) / 255, green: Double(rgb.g) / 255, blue: Double(rgb.b) / 255)
            },
            set: { color in
                guard let ns = NSColor(color).usingColorSpace(.sRGB) else { return }
                let rgb = RGB(r: UInt8((ns.redComponent * 255).rounded()),
                              g: UInt8((ns.greenComponent * 255).rounded()),
                              b: UInt8((ns.blueComponent * 255).rounded()))
                var s = c.state
                while s.zoneColors.count < EffectEncoder.ledCount { s.zoneColors.append(s.zoneColors.first ?? rgb) }
                if s.mode == .custom && !s.linkZones {
                    s.zoneColors[zone] = rgb
                } else {
                    s.zoneColors = Array(repeating: rgb, count: EffectEncoder.ledCount)
                }
                c.state = s
            })
    }
}
