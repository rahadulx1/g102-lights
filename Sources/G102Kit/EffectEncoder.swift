/// Builds params for HID++ RGB Effects (0x8071) setRgbClusterEffect / Color LED Effects (0x8070) setZoneEffect.
public enum EffectEncoder {
    public enum Effect: UInt8 { case off = 0x00, fixed = 0x01, cycle = 0x03, wave = 0x04, breathing = 0x0A }

    /// Period in ms: speed 0 → 20000, speed 1 → 1000.
    static func periodMs(_ speed: Double) -> UInt16 {
        let ms = 20000 - min(max(speed, 0), 1) * 19000
        return UInt16(min(max(ms.rounded(), 1000), 20000))
    }

    static func percent(_ v: Double) -> UInt8 { UInt8((min(max(v, 0), 1) * 100).rounded()) }
    static func scale(_ c: UInt8, _ b: Double) -> UInt8 { UInt8((Double(c) * min(max(b, 0), 1)).rounded()) }

    public static func params(for state: LightingState, zone: Int, persist: Bool) -> [UInt8] {
        var p = [UInt8](repeating: 0, count: 13)
        p[0] = UInt8(truncatingIfNeeded: zone)
        p[12] = persist ? 1 : 0
        let effect: Effect = state.brightness <= 0 ? .off : {
            switch state.mode {
            case .off: return .off
            case .solid, .custom: return .fixed
            case .breathing: return .breathing
            case .cycle: return .cycle
            case .wave: return .wave
            }
        }()
        p[1] = effect.rawValue
        let c = state.color(forZone: zone)
        let period = periodMs(state.speed)
        switch effect {
        case .off:
            break
        case .fixed:
            p[2] = scale(c.r, state.brightness); p[3] = scale(c.g, state.brightness); p[4] = scale(c.b, state.brightness)
        case .breathing:
            p[2] = c.r; p[3] = c.g; p[4] = c.b
            p[5] = UInt8(period >> 8); p[6] = UInt8(period & 0xFF)
            p[8] = percent(state.brightness)
        case .cycle, .wave:
            p[7] = UInt8(period >> 8); p[8] = UInt8(period & 0xFF)
            p[9] = percent(state.brightness)
        }
        return p
    }
}
