# v0.1.5

Mobile settings, notch-safe buttons, and monster sound timing.

- Phones can now pick any render scale from 30% to 100%; the smaller options are no longer greyed out.
- Anti-aliasing can be turned off on phones, which helps low-end devices keep a steady frame rate.
- The `LEFT`, `RIGHT`, `FLASHLIGHT` and `Pause` buttons move clear of notches, camera cutouts and system bars, and stay close to the edges when there is no cutout.
- Watok and Stefos now play their sound when they disappear, not the instant the flashlight hits them.
- The debug overlay no longer turns on GPU frame timing on phones and updates twice as often as before, so it does not drag the frame rate down.
- The `Window` and `Hall` hotspot buttons are back; the touch-control spacing no longer hides them.
- The main menu checks GitHub for a newer release and shows an `Update available` button that opens the latest release page.
- Sliding a finger from `LEFT` to `RIGHT` switches the turn direction.
- Sliding onto `FLASHLIGHT` does not turn it on. It only works while its own button is held.
- The mobile preset keeps shadows off and the 3D render scale at 80% by default.
