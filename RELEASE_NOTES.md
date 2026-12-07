# v0.0.6

Reflection, boot splash and mobile controls fix.

- Turning `Reflections` off now also removes specular light highlights, so lights are no longer mirrored on glossy surfaces such as the whiteboard, glass and metal trim.
- The default Godot boot splash has been removed; the game now starts straight into its black background and custom welcome screen.
- On mobile, holding the middle screen zone now keeps the flashlight on and releasing it lowers the flashlight, matching desktop controls instead of toggling.

# v0.0.5

Settings and performance update.

- The mesh detail setting is gone and has been replaced by a `Reflections` toggle. `PC` turns screen-space reflections on, while `Laptop` and `Mobile` leave them off.
- Reflections off also disables reflected sky light, saving the reflection pass and its lighting cost. Android always runs with reflections off because the mobile renderer does not support SSR.
- Desks, chairs, lockers, stationery and outdoor shrubs are batched into `MultiMeshInstance3D` nodes at startup, reducing draw calls in the classroom and the yard.
- The menu music analyser now reuses a fixed frequency-band table and the menu stops processing while it is hidden during play.

# v0.0.4

Welcome screen, battery and cleanup update.

- New animated welcome screen with the Swamp Sim shark logo, the welcome sound and a "Made by Matko802" credit. Press any key or click to continue.
- The flashlight now flickers and buzzes below 20% battery and dies permanently at 0%; the model can still be drawn, but the lamp stays dark. The battery HUD is a six-segment gauge and reads `0% DEAD` when the cell is spent.
- The game icon now uses the SOŠE app logo.
- Unused models, textures, scripts, probe scenes and backup files were removed.

# v0.0.3

Performance, controls and low-poly update.

- Mouse panning now starts only when the cursor reaches the outer 40 pixels of either side of the screen, and turns at one constant speed instead of speeding up toward the edge. The cursor hides while you use the keyboard and comes back when you move the mouse.
- The system mouse recenters when you return to the desk, so it is already in place for the next turn.
- The `Back` button now stays fixed at the bottom centre of the screen while you are at the window or the hall.
- Press `W` to walk to the visible `Window` or `Hall` hotspot you are looking at, and `S` to return to the desk.
- `A` and `D` turn the camera. The cursor is never captured or locked, and it hides while you use the keyboard.
- Hold the right mouse button to use the flashlight, just like `F`.
- Android no longer lets you look up or down.
- The outside is now a 2D conifer forest: crossed-plane trees replace the high-poly 3D pines, with a continuous wall of trees behind them. This removes millions of triangles and fixes the frame rate on mobile.
- The unused prop models were deleted, and the desks, chairs, storage, plant and shrubs were remade as low-poly meshes in Blender. `Assets/Models/` is 60% smaller and the classroom loses about 500,000 instanced triangles.
- The moonlight comes from high above the tree line, and the whole night is neutral dark grey instead of blue.
- The main menu no longer opens darker than the game; it uses the same moonlight direction as the classroom from the first frame, so opening and closing Settings no longer changes the brightness.
- Play as the night guard in a school classroom: look around, check the window and the hall, and keep watch until morning.
- Watok, Stefos, the hall figure and the shade each have one spawn point and a flashlight window to survive.
- Watok appears 30 seconds into the night and can return several times if you flash it away. Stefos appears on a less predictable delay, is fully opaque instead of faintly see-through, and kills on contact with no grace window.
- Stefos speeds up every second he stays unflashed, up to a cap, and resets to base speed each time he appears.
- The jumpscare plays inside the 3D scene: the camera flies to the monster and zooms onto its head instead of pasting a picture over the screen.
- Hold `F` to raise the handheld flashlight; the beam turns on instantly, the model eases in and out, and the light illuminates the room.
- The flashlight has a battery percentage next to a battery icon; the battery drains while the light is on and the flashlight stops working at 0%.
- Desktop builds support mouse-look, `F11` fullscreen and the `F3` performance overlay.
- Android build supports scene-node touch controls: hold the left or right screen edge to turn, drag to turn horizontally, and hold the on-screen `FLASHLIGHT` button; `PAUSE` pauses.
