# v0.1.8

Hotspot buttons now follow the rendered camera, plus more low-end headroom.

- The Desk, Window and Hall hotspot buttons use the interpolated camera transform instead of the 30 Hz physics pose. They now track the camera every rendered frame instead of stepping between physics ticks.
- Added a **Mesh Detail** setting (Low, Medium, High) that raises or lowers mesh LOD bias. The mobile preset starts on Low, desktop presets start on High.
- Ceiling-light flicker updates are capped at 30 Hz, cutting repeated light and emission-material updates on high-refresh displays.
- Small decor no longer casts shadows, trimming the shadow pass when shadows are enabled.
- All new and existing quality settings remain available on phones and adjustable from the settings menu.
