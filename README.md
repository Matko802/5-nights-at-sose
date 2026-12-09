# 5 Nights at SOŠE

A FNAF-style night horror game set in a Slovak school. Sit at the desk, watch the window and the hallway, and survive until 6:00. One night lasts 12 real minutes.

## Download

| Platform | File | Requirements |
| --- | --- | --- |
| Android | [5-Nights-at-SOSE-Android-arm64.apk](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Android-arm64.apk) | Android 8+, arm64 |
| Windows | [5-Nights-at-SOSE-Windows-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Windows-x86_64.zip) | Windows 10/11, x64 |
| Linux | [5-Nights-at-SOSE-Linux-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Linux-x86_64.zip) | x86_64 Linux |

## What's new in 0.1.9

- Monsters and the player stop ticking when idle, so hidden or disabled actors cost no physics time.
- The hall figure runs on the 30 Hz tick with smooth interpolated movement, and its timers fire on physics frames.
- Flashlight cone checks use cheaper dot-product math and skip unchanged light and alpha writes.
- Cached map hitboxes remove the duplicate full-map scan when navigation is first built.
- No visual or gameplay changes; all quality settings remain available on phones and desktop.

## What's new in 0.1.8

- Hotspot buttons now follow the interpolated rendered camera instead of stepping at the 30 Hz physics rate.
- Added a **Mesh Detail** setting (Low, Medium, High); the mobile preset starts on Low.
- Ceiling-light flicker updates are capped at 30 Hz to avoid redundant light and material updates on high-refresh displays.
- Small decor no longer casts shadows, reducing the shadow pass when shadows are enabled.

## What's new in 0.1.7

- Physics interpolation is enabled and movement now runs on the 30 Hz physics tick, so the camera, player walk and monsters stay smooth while rendering at any frame rate.
- Teleports, respawns and jumpscare cuts reset interpolation, avoiding streaks between positions.
- The flashlight keeps its responsive per-frame sway without being interpolated.
- Restored the mobile renderer setting.

## What's new in 0.1.6

- Added Texture Quality (25%, 50%, 75%, 100%), Normal Maps, Vignette and Menu Effect settings, all available on phones.
- The mobile preset starts at 60% render scale, anti-aliasing off, 50% textures and normal maps off.
- Sky lighting updates are throttled, and ceiling fixtures are batched into far fewer draw calls.
- TAA, MSAA, 60 FPS and Unlimited are no longer locked or removed on mobile. Tune the settings to your device.
- Fixed a script warning in the touch controls.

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
