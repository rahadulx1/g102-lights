# Button Remapping — Design

## Intent
Let the user reassign the G102's Middle, Back, Forward and DPI buttons from the menu bar app,
e.g. Forward → Back, Back → Double click, DPI → Play/Pause. Works while the app runs (user's choice).

## Hardware findings (verified on the user's G102, 2026-12-13)
- 6 buttons. Mouse Button Spy (0x8110) at index 0x10; Onboard Profiles (0x8100) at index 0x0F, mode 1 = onboard.
- Middle/Back/Forward reach macOS as ordinary mouse buttons (CGEvent buttonNumber 2/3/4); spy does not report them.
- DPI is handled inside the mouse in onboard mode. In host mode (0x8100 fn1 setMode [0x02]) + spy (0x8110 fn1 startSpy),
  DPI arrives as a spy notification (feature 0x10, fn 0, 16-bit big-endian mask, DPI = 0x0020) and no longer changes DPI.
  Mode is volatile: replug restores onboard mode.

## Goals
- "Buttons" section: Middle, Back, Forward, DPI, each with an action picker.
- Actions: Default, Left click, Right click, Middle click, Back, Forward, Double click,
  Play/Pause, Next track, Previous track, Volume up, Volume down, Mute, Disabled.
- Left/Right can't be remapped (no lock-out).
- Remaps saved with presets and restored on launch / reconnect.

## Non-goals
- Remaps when the app isn't running; onboard macros.
- Keyboard-shortcut action (proposed earlier; deferred — needs a shortcut recorder).
- Per-app remaps.

## Constraints
- Needs Accessibility permission (event tap that suppresses + posts events). App explains and links to Settings.
- macOS events don't say which mouse a button came from: Middle/Back/Forward remaps apply to every mouse.
- Host mode only while DPI is remapped; on quit, stop spy and restore onboard mode.

## Approaches
1. **App-based: CGEventTap for Middle/Back/Forward + host-mode Button Spy for DPI (chosen)** — any action, double click trivial.
2. Onboard profile rewrite — survives without app, but double click needs on-mouse macros; risky flash writes. Rejected by user.
3. Event tap only — can't see DPI at all.

## Left to the builder
- Action → CGEvent synthesis details (media keys via NSEvent systemDefined subtype 8 with NX_KEYTYPE_*).
