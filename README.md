# 5 Nights at SOŠE

A FNAF-style night horror game set in a Slovak school. Sit at the desk, watch the window and the hallway, and survive until 6:00. One night lasts 12 real minutes.

## Download

| Platform | File | Requirements |
| --- | --- | --- |
| Android | [5-Nights-at-SOSE-Android-arm64.apk](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Android-arm64.apk) | Android 8+, arm64 |
| Windows | [5-Nights-at-SOSE-Windows-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Windows-x86_64.zip) | Windows 10/11, x64 |
| Linux | [5-Nights-at-SOSE-Linux-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Linux-x86_64.zip) | x86_64 Linux |

## What's new in 0.1.4

- The debug overlay no longer turns on GPU frame timing on phones and updates twice as often as before, so it does not drag the frame rate down.
- The `Window` and `Hall` hotspot buttons are back; the touch-control spacing no longer hides them.
- The `LEFT`, `RIGHT` and `FLASHLIGHT` buttons sit close to the screen edges again.
- The main menu checks GitHub for a newer release and shows an `Update available` button that opens the latest release page.
- `LEFT` and `RIGHT` are handled before the rest of the UI, so an invisible overlay can no longer swallow the touch.
- Sliding a finger from `LEFT` to `RIGHT` switches the turn direction.
- Sliding onto `FLASHLIGHT` does not turn it on. It only works while its own button is held.
- The mobile preset is lighter: shadows are off and the 3D render scale defaults to 80%.
- The 3D render scale is no longer forced back to 100% on phones, so the lowest setting actually applies.
- Periodic sky and view-culling updates were slowed down to remove the small stutters on phones.
- Physics ticks run at 30 Hz because the game does not use physics bodies.

## Controls

- **Mouse / A / D** — turn; the view turns while the cursor stays at the screen edge
- **F / right mouse (hold)** — flashlight
- **W / S** — walk to the window or hall, and back to the desk
- **Esc** — pause
- **F3** — performance overlay
- **F11** — fullscreen
- **Touch** — `LEFT` / `RIGHT` turn buttons at the bottom-left and `FLASHLIGHT` at the bottom-right; hold them to keep turning or keep the light on

## Monsters

- **Watok** — invisible at the window until the flashlight reveals it. Footsteps are the warning.
- **Stefos** — walks toward you when unseen, speeds up over time, and retreats when flashed.
- **The hall figure** — invisible in the dark, steps toward the door every 20 seconds, and jumpscares at the door. Flash it twice to send it back to its spawn.

The game-over screen names the killer.

## Building

Install Godot 4.7 with export templates, then:

```bash
godot --headless --path . --export-release "Linux" build/5-nights-at-sose.x86_64
godot --headless --path . --export-release "Windows" build/5-nights-at-sose.exe
godot --headless --path . --export-release "Android" build/5-nights-at-sose.apk
```

`.github/workflows/release.yml` builds all three on every `v*` tag.

## Credits

See [CREDITS.md](CREDITS.md).
