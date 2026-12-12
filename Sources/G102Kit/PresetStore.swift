import Foundation

public struct Preset: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var state: LightingState
}

/// Current look, the look to restore after "Off", and named presets — persisted on every change.
public final class PresetStore {
    private let defaults: UserDefaults

    public var current: LightingState { didSet { write(current, "current") } }
    public var lastOnState: LightingState? { didSet { write(lastOnState, "lastOnState") } }
    public private(set) var presets: [Preset] { didSet { write(presets, "presets") } }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        current = Self.read(LightingState.self, "current", defaults) ?? .default
        lastOnState = Self.read(LightingState.self, "lastOnState", defaults)
        presets = Self.read([Preset].self, "presets", defaults) ?? []
    }

    @discardableResult
    public func save(name: String) -> Preset {
        var trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            var n = presets.count + 1
            while presets.contains(where: { $0.name == "Preset \(n)" }) { n += 1 }
            trimmed = "Preset \(n)"
        }
        if let i = presets.firstIndex(where: { $0.name == trimmed }) {
            presets[i].state = current
            return presets[i]
        }
        let p = Preset(id: UUID(), name: trimmed, state: current)
        presets.append(p)
        return p
    }

    public func delete(_ id: UUID) { presets.removeAll { $0.id == id } }

    public func apply(_ id: UUID) {
        if let p = presets.first(where: { $0.id == id }) { current = p.state }
    }

    private func write<T: Encodable>(_ value: T?, _ key: String) {
        if let value, let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
        else { defaults.removeObject(forKey: key) }
    }

    private static func read<T: Decodable>(_ type: T.Type, _ key: String, _ d: UserDefaults) -> T? {
        d.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}
