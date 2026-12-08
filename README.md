# 5 Nights at SOŠE

A FNAF-style night horror game set in a Slovak school. Sit at the desk, watch the window and the hallway, and survive until 6:00. One night lasts 12 real minutes.

## Download

| Platform | File | Requirements |
| --- | --- | --- |
| Android | [5-Nights-at-SOSE-Android-arm64.apk](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Android-arm64.apk) | Android 8+, arm64 |
| Windows | [5-Nights-at-SOSE-Windows-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Windows-x86_64.zip) | Windows 10/11, x64 |
| Linux | [5-Nights-at-SOSE-Linux-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Linux-x86_64.zip) | x86_64 Linux |

## What's new in 0.0.8

- The hall figure now teleports one step closer every 20 seconds instead of gliding. After two flashes it returns to its spawn point and stays visible there until the retreat timer ends.
- Watok appears instantly when the flashlight finds it, with no fade-in.
- The game-over screen names the monster that caught you.
- The flashlight now uses the Swamp Sim model with its albedo texture.
- The main menu shows the current version number under the buttons.
- The Android launcher icon is sized correctly instead of overflowing.
- New mobile layout: always-visible `LEFT` / `RIGHT` turn buttons at the bottom-right, with `FLASHLIGHT` above them.
- Turning reflections off also removes the specular highlights that lights cast on glossy surfaces.
- The Godot boot splash is gone.

## Controls

- **Mouse / A / D** — turn; the view turns while the cursor stays at the screen edge
- **F / right mouse (hold)** — flashlight
- **W / S** — walk to the window or hall, and back to the desk
- **Esc** — pause
- **F3** — performance overlay
- **F11** — fullscreen
- **Touch** — `LEFT` / `RIGHT` turn buttons and `FLASHLIGHT` at the bottom-right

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
