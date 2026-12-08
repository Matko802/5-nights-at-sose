# v0.1.2

Update check and touch reliability.

- The main menu now checks GitHub for a newer release and shows an `Update available` button that opens the latest release page.
- `LEFT` and `RIGHT` are handled before the rest of the UI, so an invisible overlay or gesture area can no longer swallow the touch.
- Sliding a finger from `LEFT` to `RIGHT` now switches the turn direction again.
- Sliding onto `FLASHLIGHT` no longer turns it on. It only works while its own button is held.
- The touch buttons and the in-game hotspots moved further from the screen edges and no longer overlap.
- The mobile preset is lighter: shadows are off and the 3D render scale defaults to 80%.
- The 3D render scale is no longer forced back to 100% on phones, so the lowest setting actually applies.
- Periodic sky and view-culling updates were slowed down to remove the small stutters on phones.
- Physics ticks run at 30 Hz because the game does not use physics bodies.
