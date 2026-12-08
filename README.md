# 5 Nights at SOŠE

A FNAF-style night horror game set in a Slovak school. Sit at the desk, watch the window and the hallway, and survive until 6:00. One night lasts 12 real minutes.

## Download

| Platform | File | Requirements |
| --- | --- | --- |
| Android | [5-Nights-at-SOSE-Android-arm64.apk](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Android-arm64.apk) | Android 8+, arm64 |
| Windows | [5-Nights-at-SOSE-Windows-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Windows-x86_64.zip) | Windows 10/11, x64 |
| Linux | [5-Nights-at-SOSE-Linux-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Linux-x86_64.zip) | x86_64 Linux |

## What's new in 0.0.9

- Holding `LEFT` or `RIGHT` now turns continuously like holding `A` / `D` on PC, and keeps turning when your finger slides off the button.
- Holding `FLASHLIGHT` while turning works now because each touch is tracked separately.
- The touch buttons moved away from the screen edges, so Android's back and home gestures no longer steal the left button.
- The `Window`, `Hall` and `Back` labels stay above the touch buttons instead of covering them.
- The hall figure hides again when the flashlight is off during its retreat, and reappears when the light is back on.
- The route to the window is a direct line on every platform again, because the re-authored path hitboxes now ship with the game instead of only living in the editor.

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
