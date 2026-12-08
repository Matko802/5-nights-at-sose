# v0.0.9

Mobile controls and hall figure fix.

- Holding `LEFT` or `RIGHT` now turns continuously like holding `A` / `D` on PC, and keeps turning when your finger slides off the button.
- Holding `FLASHLIGHT` while turning works now because each touch is tracked separately.
- The touch buttons moved away from the screen edges, so Android's back and home gestures no longer steal the left button.
- The `Window`, `Hall` and `Back` labels stay above the touch buttons instead of covering them.
- The hall figure hides again when the flashlight is off during its retreat, and reappears when the light is back on.
- The route to the window is a direct line on every platform again, because the re-authored path hitboxes now ship with the game instead of only living in the editor.
