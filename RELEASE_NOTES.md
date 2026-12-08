# v0.1.6

Mobile performance and a fully open settings menu.

- Added Texture Quality (25%, 50%, 75%, 100%), Normal Maps, Vignette and Menu Effect settings. Every option stays available on phones, so you can tune the game to your device instead of having features hidden from you.
- The mobile preset now starts at 60% render scale, anti-aliasing off, 50% textures and normal maps off. Raise any of them on a stronger phone.
- Sky updates are throttled separately from the clock, so the procedural sky no longer rebuilds its lighting map several times per second.
- Ceiling light fixtures are batched into a handful of draw calls instead of 88.
- TAA, MSAA, 60 FPS and Unlimited are no longer locked or removed on mobile.
- Fixed a script warning caused by a variable in the touch controls.
