# v0.1.4

Debug overlay performance.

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
