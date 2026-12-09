# v0.1.7

Smoother motion at a lower CPU cost.

- Physics interpolation is now enabled. The player camera, walk animation and monsters update on the 30 Hz physics tick, so movement stays smooth while rendering at any frame rate.
- Teleports, respawns and jumpscare camera cuts reset interpolation, so they no longer streak between positions.
- The held flashlight keeps its per-frame sway without interpolation, so it stays responsive in your hand.
- Restored the mobile renderer setting to the project configuration.
