# G102 LIGHTSYNC Menu Bar RGB Controller — Design

## Intent
Control every RGB option of a Logitech G102 LIGHTSYNC mouse from the macOS menu bar,
without Logitech G HUB.

## Goals
- Menu bar icon → popover with:
  - Mode: Solid, Breathing, Color Cycle, Wave, Custom (per-zone colors)
  - Color picker per zone (3 zones), with "link zones" toggle
  - Speed and brightness sliders
  - Named presets (save / apply / delete)
  - Off toggle, Launch at login
- Live preview while dragging controls.
- Re-apply last look on mouse reconnect and on wake from sleep.
- Built-in (hardware) effects persist on the mouse without the app.

## Non-goals (for now)
- Audio-reactive or screen-matching modes (possible later).
- DPI, buttons, or other non-lighting settings.

## Anti-goals
- Must not require G HUB or any third-party install.
- Must not leave the mouse in a broken/unlit state if the app quits.

## Constraints
- macOS 27, Swift 6.4 Command Line Tools only (no Xcode) → SwiftPM build + script that assembles the `.app` bundle.
- Device: Logitech VID 0x046D, HID++ 2.0 over the vendor-defined HID interface.
- G HUB running concurrently will conflict.

## Approaches
1. **Native Swift/SwiftUI app talking HID++ via IOKit (chosen)** — single self-contained app, no dependencies.
2. Wrap OpenRGB as a backend — far heavier install, a server to run, defeats "no extra installs".
3. Electron/web UI + node-hid — large app, needs Node; no benefit here.

## Decided
- Swift + SwiftUI `MenuBarExtra`, IOKit `IOHIDManager` for device I/O.
- Project lives in `~/Documents/logi-rgb`.
- Settings/presets stored in UserDefaults.

## Left to the builder
- Exact HID++ feature/function indices (discover via feature 0x0001 lookup at runtime).
- Custom mode implementation detail (per-zone static vs. software streaming).
