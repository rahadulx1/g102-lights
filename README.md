# G102 Lights

A small macOS menu bar app for the RGB lighting on a **Logitech G102 / G203 LIGHTSYNC** mouse. It doesn't need G HUB.

- Modes: Solid, Breathe, Cycle, Wave, Zones (separate colors for the 3 LEDs) and Off
- Color, speed and brightness controls that change the mouse live
- Named presets
- Reapplies your last look when the mouse is plugged back in and when the Mac wakes
- Optional launch at login

Solid, Breathe, Cycle and Wave are saved on the mouse and keep working when the app isn't running.
Zones needs the app running. The mouse goes back to its saved effect when it is unplugged.

## Build & install

Needs macOS 14+ and the Xcode Command Line Tools (`xcode-select --install`).

```bash
scripts/setup-signing.sh              # once: creates a local signing certificate (see Permission below)
scripts/build-app.sh --install        # builds and copies to ~/Applications
open ~/Applications/"G102 Lights.app"
```

## Permission

The mouse's lighting controls share a USB connection with a keyboard-type input, so macOS requires
**Input Monitoring** permission. On first launch, approve the prompt, or go to
System Settings → Privacy & Security → Input Monitoring and turn on **G102 Lights**. Then click **Relaunch** in the menu.

Button remaps also need **Accessibility** permission, so the app can send clicks and media keys.

Run `scripts/setup-signing.sh` once before building. It creates a self-signed certificate called
"G102 Lights Local Signing" in your login keychain, so every build has the same signing identity and macOS keeps
both permissions across rebuilds. Without it, builds are signed ad hoc, which makes macOS treat each build as a new
app, and you have to grant the permissions again. The certificate only signs this app on your Mac. To remove it,
delete it in Keychain Access.

## G HUB

If Logitech G HUB is running, it may override the lighting. The menu shows a warning when it detects G HUB.

## Command-line tool

```bash
swift run g102ctl info
swift run g102ctl solid FF0000
swift run g102ctl zones FF0000 00FF00 0000FF
swift run g102ctl breathe 00FF00 | cycle | wave | off
```

## Tests

```bash
swift run G102KitTests
```

(The Command Line Tools don't include a working XCTest or swift-testing, so the tests run as a small executable.)

## Uninstall

Quit from the menu, then delete `~/Applications/G102 Lights.app` and remove it from Input Monitoring.

## Credits

The HID++ byte layout for this mouse follows OpenRGB's `LogitechG203LController`, and was checked against a real G102.

## License

MIT, see [LICENSE](LICENSE). Not affiliated with or endorsed by Logitech.
