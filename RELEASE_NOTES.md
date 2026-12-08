# v0.1.1

Touch input and mobile performance.

- The in-game touch buttons are now real GUI controls that sit above the rest of the UI, so `LEFT` registers every press.
- `LEFT` and `RIGHT` are larger and sit further away from the screen edges.
- Sliding no longer switches the flashlight. It stays on only while its own button is held.
- The mobile preset is lighter: shadows are off and the 3D render scale defaults to 80%.
- The 3D render scale is no longer forced back to 100% on phones, so the lowest setting actually applies.
- Periodic sky and view-culling updates were slowed down to remove the small stutters on phones.
- Physics ticks run at 30 Hz because the game does not use physics bodies.
