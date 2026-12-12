import Foundation
@testable import G102Kit

func effectEncoderTests() {
    let red = RGB(r: 255, g: 0, b: 0)
    func state(_ mode: Mode, colors: [RGB] = [RGB(r: 255, g: 0, b: 0)], linked: Bool = true,
               speed: Double = 0.5, brightness: Double = 1) -> LightingState {
        LightingState(mode: mode, zoneColors: colors, linkZones: linked, speed: speed, brightness: brightness)
    }

    test("solidFullBrightness") {
        let p = EffectEncoder.params(for: state(.solid), zone: 2, persist: false)
        expectEqual(Array(p.prefix(5)), [2, 0x01, 255, 0, 0])
    }
    test("solidHalfBrightnessScalesColor") {
        let p = EffectEncoder.params(for: state(.solid, brightness: 0.5), zone: 0, persist: false)
        expectEqual(Array(p.prefix(5)), [0, 0x01, 128, 0, 0])
    }
    test("breathingSpeedOneIsOneSecond") {
        let p = EffectEncoder.params(for: state(.breathing, speed: 1), zone: 0, persist: false)
        expectEqual(p[1], 0x0A)
        expectEqual(Array(p[2...4]), [255, 0, 0])
        expectEqual(Array(p[5...6]), [0x03, 0xE8])
        expectEqual(p[8], 100)
    }
    test("breathingSpeedZeroIsTwentySeconds") {
        let p = EffectEncoder.params(for: state(.breathing, speed: 0), zone: 0, persist: false)
        expectEqual(Array(p[5...6]), [0x4E, 0x20])
    }
    test("cycleLayout") {
        let p = EffectEncoder.params(for: state(.cycle, speed: 1, brightness: 0.5), zone: 1, persist: false)
        expectEqual(Array(p.prefix(2)), [1, 0x03])
        expectEqual(Array(p[7...8]), [0x03, 0xE8])
        expectEqual(p[9], 50)
    }
    test("waveUsesCycleSlots") {
        let p = EffectEncoder.params(for: state(.wave, speed: 0), zone: 0, persist: false)
        expectEqual(p[1], 0x04)
        expectEqual(Array(p[7...8]), [0x4E, 0x20])
    }
    test("customUsesPerZoneColor") {
        let colors = [red, RGB(r: 0, g: 255, b: 0), RGB(r: 0, g: 0, b: 255)]
        let p = EffectEncoder.params(for: state(.custom, colors: colors, linked: false), zone: 1, persist: false)
        expectEqual(Array(p.prefix(5)), [1, 0x01, 0, 255, 0])
    }
    test("linkedSolidUsesFirstColor") {
        let colors = [red, RGB(r: 0, g: 255, b: 0)]
        let p = EffectEncoder.params(for: state(.solid, colors: colors, linked: true), zone: 1, persist: false)
        expectEqual(Array(p[2...4]), [255, 0, 0])
    }
    test("unlinkedSolidUsesZoneColor") {
        let colors = [red, RGB(r: 0, g: 255, b: 0)]
        let p = EffectEncoder.params(for: state(.solid, colors: colors, linked: false), zone: 1, persist: false)
        expectEqual(Array(p[2...4]), [0, 255, 0])
    }
    test("missingZoneColorFallsBackToFirst") {
        let p = EffectEncoder.params(for: state(.custom, colors: [red], linked: false), zone: 2, persist: false)
        expectEqual(Array(p[2...4]), [255, 0, 0])
    }
    test("zeroBrightnessIsOff") {
        let p = EffectEncoder.params(for: state(.breathing, brightness: 0), zone: 0, persist: false)
        expectEqual(p[1], 0x00)
    }
    test("offMode") {
        let p = EffectEncoder.params(for: state(.off), zone: 0, persist: true)
        expectEqual(Array(p.prefix(2)), [0, 0x00])
    }
    test("persistFlag") {
        expectEqual(EffectEncoder.params(for: state(.solid), zone: 0, persist: true)[12], 1)
        expectEqual(EffectEncoder.params(for: state(.solid), zone: 0, persist: false)[12], 0)
    }
    test("stateJSONRoundTrip") {
        let s = state(.custom, colors: [red, RGB(r: 1, g: 2, b: 3)], linked: false, speed: 0.3, brightness: 0.7)
        let back = try JSONDecoder().decode(LightingState.self, from: JSONEncoder().encode(s))
        expectEqual(back, s)
    }
    test("defaultState") {
        let d = LightingState.default
        expectEqual(d.mode, .solid)
        expectEqual(d.zoneColors, Array(repeating: RGB(r: 0x00, g: 0xA0, b: 0xFF), count: 3))
        expectEqual(d.linkZones, true)
    }
}
