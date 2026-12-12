# Button Remapping Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Remap Middle/Back/Forward/DPI to chosen actions from the menu bar app.
**Architecture:** Pure mapping model + spy-mask decoding in G102Kit (tested); `ButtonRemapper` in the app owns a CGEventTap and posts synthesized events; `G102Session` gains host-mode + spy control; LightingController wires it to the UI and presets.
**Tech Stack:** Swift, CoreGraphics event taps, IOKit HID++.
**Spec:** `docs/superpowers/specs/2026-12-13-button-remap-design.md`

## Global Constraints
- Remappable: `.middle, .back, .forward, .dpi` only. CGEvent buttonNumber: middle 2, back 3, forward 4. DPI spy bit `0x0020`.
- Host mode only while DPI ≠ Default; always restore onboard mode (`0x8100 fn1 [0x01]`) + stopSpy on quit/disable.
- Tests: `swift run G102KitTests`.

## Review Focus
1. Accessibility not granted → section shows a notice + "Open Settings"; remaps inactive; nothing crashes.
2. App quits while DPI remapped → onboard mode restored (DPI works again).
3. Synthesized events must not be re-captured by our own tap (loop) — tag them.
4. Mouse replug while DPI remapped → host mode + spy re-enabled on connect.
5. Double click lands as a real double click (clickState 1 then 2) at the cursor position.

### Task 1: Mapping model (G102Kit)
**Files:** Create `Sources/G102Kit/ButtonMapping.swift`, `Tests/G102KitTests/ButtonMappingTests.swift`
**Produces:** `enum MouseButton: String, Codable, CaseIterable { middle, back, forward, dpi }` with `var cgButtonNumber: Int?` (2,3,4,nil), `static func from(cgButtonNumber:) -> MouseButton?`, `static func pressedInSpyMask(_ mask: UInt16) -> Set<MouseButton>` (dpi when mask & 0x20);
`enum ButtonAction: String, Codable, CaseIterable { default, leftClick, rightClick, middleClick, back, forward, doubleClick, playPause, nextTrack, previousTrack, volumeUp, volumeDown, mute, disabled }` with `var title: String`;
`struct ButtonMap: Codable, Equatable { var actions: [MouseButton: ButtonAction]; func action(for:) -> ButtonAction (missing → .default); var needsHostMode: Bool (dpi ≠ default); var isEmpty: Bool }`.
`LightingState`/`Preset` unaffected; `PresetStore` gains `var buttonMap: ButtonMap` persisted under "buttonMap" and `Preset.buttons: ButtonMap?` (optional for old presets; save stores it, apply restores it when present).
- [ ] Tests: number mapping both ways; spy mask 0x20 → [.dpi], 0x01 → []; missing action → .default; needsHostMode; ButtonMap JSON round-trip; store persists buttonMap; old preset JSON without `buttons` decodes; apply restores buttons.
- [ ] RED → implement → GREEN → commit.

### Task 2: HID++ host mode + spy (G102Kit)
**Files:** Create `Sources/G102Kit/G102Session+Buttons.swift`; modify `HIDDevice.swift`
**Produces:** `G102Session.setButtonSpy(_ on: Bool) throws` (on: 0x8100 setMode 2 then 0x8110 startSpy; off: stopSpy then setMode 1); `var onSpyMask: ((UInt16) -> Void)?` — input callback routes unsolicited 0x8110 fn0 reports (swID 0) to it when not inside a request; `request` also forwards such reports it skips.
- [ ] Verify on hardware with `g102ctl listen` rewritten to use these APIs: DPI presses print `dpi`. Remove spike code.
- [ ] Commit.

### Task 3: Event tap + action synthesis (app)
**Files:** Create `Sources/G102Lights/ButtonRemapper.swift`
**Produces:** `@MainActor final class ButtonRemapper { var map: ButtonMap; var isTrusted: Bool; func start() -> Bool; func perform(_ action: ButtonAction, pressed: Bool) }`
- Tap: `.cgSessionEventTap`, head insert, events otherMouseDown/Up; if mapped ≠ default, swallow and `perform`. Synthesized events carry `eventSourceUserData = 0x47313032` and are passed through untouched. Re-enable tap on `tapDisabledByTimeout`.
- Actions fire on press (click actions mirror press/release for left/right/middle clicks so drags work); double click = down/up clickState 1, down/up clickState 2; back/forward = otherMouse button 3/4; media = NSEvent.otherEvent(.systemDefined, subtype 8, data1 = key<<16 | (down?0xA:0xB)<<8) for NX_KEYTYPE_PLAY 16, NEXT 17, PREVIOUS 18, SOUND_UP 0, SOUND_DOWN 1, MUTE 7.
- [ ] `swift build` clean. Commit.

### Task 4: UI + wiring
**Files:** Modify `LightingController.swift`, `PopoverView.swift`
- Buttons section: 4 rows (`Picker` per button with ButtonAction titles). Accessibility notice when not trusted (`AXIsProcessTrustedWithOptions` prompt once; "Open Settings" → Privacy_Accessibility; poll trust every 2 s until granted, then start tap).
- On connect / map change: `session.setButtonSpy(map.needsHostMode)`; spy mask → remapper.perform for DPI (press on rising edge, release on falling).
- `applicationWillTerminate`: `setButtonSpy(false)`.
- [ ] Build, install, user verifies: Forward→Back, Back→Double click, DPI→Play/Pause; quit app → DPI changes DPI again. Commit.
