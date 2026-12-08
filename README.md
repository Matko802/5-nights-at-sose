# 5 Nights at SOŠE

FNAF-style night game set in a school. Current build: look-only prototype (you sit at a desk in a classroom and can only look around).

## Download

| Platform | File | Requirements |
| --- | --- | --- |
| Android | [5-Nights-at-SOSE-Android-arm64.apk](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Android-arm64.apk) | Android 8+, arm64 |
| Windows | [5-Nights-at-SOSE-Windows-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Windows-x86_64.zip) | Windows 10/11, x64 |
| Linux | [5-Nights-at-SOSE-Linux-x86_64.zip](https://github.com/Matko802/5-nights-at-sose/releases/latest/download/5-Nights-at-SOSE-Linux-x86_64.zip) | x86_64 Linux |

On Linux, unpack the zip and make the game executable:

```bash
unzip 5-Nights-at-SOSE-Linux-x86_64.zip
chmod +x 5-nights-at-sose.x86_64
./5-nights-at-sose.x86_64
```

## What's new in v0.0.6

- Turning `Reflections` off now also removes the specular highlights that lights cast on glossy surfaces, so no light rays stay mirrored on the whiteboard, glass or metal trim.
- The default Godot boot splash is gone, so the game starts directly on its black background before the custom welcome screen.
- Mobile now holds the flashlight while the middle screen zone is held and lowers it on release, matching the desktop right-mouse and `F` behaviour.

## What's new in v0.0.5

- Replaced the mesh detail option with a `Reflections` toggle. `PC` enables screen-space reflections, while `Laptop` and `Mobile` keep them off.
- Turning reflections off also disables reflected sky light, which removes the extra reflection pass and its lighting cost. Android always runs with reflections off.
- Desks, chairs, lockers, stationery and outdoor shrubs are now merged into `MultiMeshInstance3D` batches at startup, cutting draw calls across the classroom and yard.
- The menu music analyser no longer allocates a new frequency band array every frame, and the menu stops processing completely while it is hidden during play.

## What's new in v0.0.4

- New animated welcome screen with the Swamp Sim shark logo, the welcome sound and a "Made by Matko802" credit. Press any key or click to continue.
- The game icon now uses the SOŠE app logo.

## What's new in v0.0.3

- Mouse panning now starts only when the cursor reaches the outer 40 pixels of either side, and the camera turns at one fixed speed instead of speeding up toward the edge. The system mouse recenters when you return to the desk.
- The `Back` button sits statically at the bottom centre of the screen while you are at the window or the hall.
- Press `W` to walk to the visible `Window` or `Hall` hotspot you are looking at, and `Space` to go back to the desk.
- Mobile no longer pitches the camera up or down; dragging turns the view horizontally only.
- The high-poly 3D forest is replaced by crossed-plane 2D conifers, with five staggered rows behind the fence and two forest-silhouette planes forming a continuous backdrop forest. This removes millions of triangles and fixes the mobile frame rate.
- The unused prop models were deleted, and the desks, chairs, storage, plant and shrubs were remade as low-poly meshes in Blender. `Assets/Models/` shrank from 47 MB to 19 MB, and the classroom lost roughly 500,000 instanced triangles.
- The moonlight now comes from nearly straight above, and the night is neutral dark grey instead of blue. The main menu starts with the same moonlight direction as the classroom, so its brightness no longer changes after opening and closing Settings.
- The jumpscare happens in the 3D scene: the camera flies to the monster and zooms onto its head instead of showing a flat picture over the game.
- Watok, Stefos and the hall figure each have exactly one spawn point. The hall figure is the white silhouette that waits at the far end of the hallway, advances every 20 seconds from 1:00, and jumpscares when it reaches the door. Watok is invisible until the flashlight reveals it; its footsteps are the only early warning. Stefos walks, turns and attacks with the flashlight window, is fully opaque, and can return after a randomized cooldown.

## Controls

- **Mouse** — the camera stays still until the cursor reaches the outer 40 pixels of the screen. Holding it in that edge zone turns the view at one constant speed, or right-click to use the flashlight. The cursor is never captured or moved, and it hides while you use the keyboard but comes back as soon as you move the mouse.
- **Window / Hall / Back** — 2D click areas. `Window` and `Hall` float toward the spot they lead to; clicking one walks the player there, turns the view onto the spot and holds it. While you are at a spot, the `Back` button stays fixed at the bottom centre of the screen and one click returns you to the desk. While walking the camera first turns toward the direction of travel, follows the route, and eases onto the spot's facing as it arrives, so walking back to the desk turns you around instead of sliding backwards.
- **W / S** — `W` walks to the visible `Window` or `Hall` hotspot you are looking at; `S` returns to the desk.
- **A / D or Left / Right arrows** — turn without the mouse.
- **F or right mouse button (hold)** — raise the handheld flashlight and keep its beam on; release to lower it. The light turns on instantly, the model eases smoothly in and out, and the battery percentage next to the flashlight icon drains while lit. Below 20% the beam stutters and buzzes, and at 0% the cell is dead: the model still draws, but the lamp never lights again until the next night.
- **Touch (Android)** — the screen is split into three hitboxes: hold the left or right edge to turn, and hold the middle 30% to use the flashlight. Dragging no longer moves the camera. `PAUSE` pauses, and the floating `Window` / `Hall` / `Back` buttons sit above the hitboxes. Each zone shows its name when used and the label fades after one second.
- **Performance overlay** — press `F3` to toggle a lightweight on-screen readout with FPS, frame time, 1%/0.1% lows, GPU/CPU time, draw calls, primitives and the GPU/screen info
- **Esc** — pause menu (press again to resume)
- **F11** — toggle borderless fullscreen (desktop only)

## Structure

- `Scenes/main.tscn` — entry scene: night environment, map, player, vignette/hint UI, menu instance
- `Scenes/Monsters/` — one dedicated scene per enemy: `watok.tscn`, `stefos.tscn`, `hall_figure.tscn`. Each instance owns a spawn marker (`WindowSpawn`, `StefosSpawn`, `HallSpawn`) in `main.tscn`; the hall figure also walks to `HallDoor`
- `Scenes/jumpscare.tscn` — screen-flash and scream overlay used by the in-scene jumpscare
- `Scenes/touch_controls.tscn` — FNAF-style hitboxes: left/right edge turn zones, a middle `FLASHLIGHT` zone, their fade-out labels and `PAUSE`
- `Scenes/battery_hud.tscn` — top-left six-segment battery gauge and percentage, driven by the flashlight battery signal
- `Scripts/battery_gauge.gd` — draws the segmented battery case and fills one bar per sixth of the remaining charge
- `Scripts/touch_controls.gd` — routes the edge/centre hitboxes to the player and menu, holds the flashlight while the centre zone is pressed and fades the labels
- `Scenes/menu.tscn` — main menu / pause menu scene (standard `Control`, `Panel`, `VBoxContainer`, `Button` nodes with a `Theme`)
- `Scenes/player.tscn` — player head with camera and the keyframed `walk` / `breath` `AnimationPlayer`, uses `Scripts/player_look.gd`
- `Scripts/player_look.gd` — FNAF 4-style camera: desktop screen-edge pan, mobile hitbox turning, walking to a spot, breathing sway
- `Scripts/view_hotspots.gd` — the `Window` / `Hall` / `Back` 2D click areas, placed from the `ViewSpots` markers
- `Scripts/render_optimizer.gd` — one-time scene trim: stops the ceiling fixtures and large furniture from casting shadows, batches the exterior vegetation and repeated classroom props, and hides the exterior/hallway when they are behind the camera
- `Scripts/menu.gd` — drives the menu scene: state changes, pausing, focus
- `Scripts/quality_settings.gd` — `QualitySettings` autoload: quality presets, per-setting overrides, persistence and live application of renderer/shadow/sky options
- `Scripts/debug_menu.gd` — `F3` performance overlay: FPS, frame time, 1%/0.1% lows, GPU/CPU time, draw calls, primitives, GPU name and screen info
- `Assets/map.tscn` — classroom + hallway and the outside night scene, grouped by purpose: `Architecture` (`Classroom`, `Hallway`, `Windows` → `WindowA` / `WindowB`), `Props`, `Lights`, `Exterior` (`Ground`, `Fence`, `Forest` → `Shrubs` / `GroundCover` / `Debris`), `Audio`. Each window is one `Node3D` holding its frame, mullion, cross, glass, sill, rod and curtains, so moving that node moves the whole window. The left wall is a `CSGCombiner3D` (`Architecture/Classroom/WallLeft`) whose two window openings are `CSGBox3D` nodes with `operation = SUBTRACTION`, so the holes are cut out of one solid wall instead of being built from wall segments
- `Assets/Props/locker.tscn` — hallway locker prop
- `Assets/Props/iron_fence.tscn` — 2.4 m wrought-iron fence panel (instanced along the yard)
- `Assets/Audio/` — looping night ambience (wind + crickets), played positionally at the windows, plus `Assets/Audio/Monsters/watok_appear.ogg` for Watok, `Assets/Audio/Lights/flashlight_toggle.ogg` and `Assets/Audio/Lights/battery_dying.ogg` for the handheld flashlight, and `Assets/Audio/jumpscare.ogg` for the jumpscare scream
- `Assets/Models/` — CC0 Poly Haven furniture and vegetation remade as low-poly meshes in Blender, the CC0 classroom curtains (`Assets/Models/curtains/`, Polygonal Mind), plus the original Blender-made digital clock in `Assets/Models/digital_clock/`. The unused Poly Haven props have been deleted
- `Assets/Props/grass_card.tscn` — crossed billboard grass card used to scatter the yard (`Assets/Textures/grass_card.png`, CC0 OpenGameArt)
- `Assets/Textures/conifer_a.svg`, `conifer_b.svg`, `conifer_c.svg` — three layered conifer silhouettes used by the crossed-plane forest
- `Assets/Textures/forest_backdrop.png` — seamless mirrored conifer-forest silhouette used for the two backdrop planes behind the tree rows
- `Assets/Props/digital_clock.tscn` — desk clock prop: the Blender model, the seven-segment screen quad and its green glow light
- `Assets/Textures/` — CC0 PBR surface textures (Poly Haven), the lunar photograph used by the sky shader, plus the enemy PNGs (`window_figure.png`, `stefos.png`, `threat_placeholder.png`)
- `CREDITS.md` — asset sources and licences
- `Scripts/flicker_light.gd` — occasional fluorescent flicker on one ceiling light
- `Scripts/night_clock.gd` — runs the 0:00–6:00 night, moves the sky and moonlight, and drives the classroom digital clock
- `Scripts/stefos_ai.gd` — self-managed Stefos threat: appears at one spot, closes in every second he is unseen, accelerates the longer he stays unflashed, avoids furniture and walls, retreats from the flashlight and jumpscares at contact
- `Scripts/hall_figure.gd` — the always-present hall silhouette: waits at the far end of the hall, advances one step every 20 seconds from 1:00, and jumpscares at the door; the flashlight pushes it back to the far end
- `Scripts/threat.gd` — Watok's invisible window threat: footsteps give it away, the flashlight beam reveals it, and it retreats after a short reveal
- `Scripts/jumpscare.gd` — white flash and scream overlay that frames the in-scene jumpscare
- `Scripts/jumpscare_camera.gd` — moves a dedicated camera to the monster and zooms onto its head while it shakes
- `Assets/Shaders/digital_clock.gdshader` — seven-segment display for the classroom digital clock
- `Scripts/ui.gd` — shows the "push the cursor to the edges" hint for a few seconds after the night starts, then fades it out

## Camera

The camera sits on the player's head and never leaves it: the room is looked at by turning in place, FNAF-style. On desktop, the view keeps the old mouse-edge rule: push the cursor into the outer 40 pixels and the camera turns at a constant speed until you bring it back. On touch devices, the screen is split into three invisible hitboxes: the left and right 20% edges turn while held, and the middle 30% holds the flashlight. Dragging no longer moves the camera on mobile. Keyboard `A` / `D` still turn on desktop.

`ViewSpots` (under `Main`) holds three `Marker3D` nodes — `Desk`, `Window`, `Hall` — that define where the player stands and where they look. Each marker's position is the standing point; its `-Z` axis is the direction to face. Move or rotate a marker in the editor and both the walk and the on-screen `Window` / `Hall` / `Back` button follow it, so the spots can be retuned without touching the script.

`ViewHotspots` is the 2D GUI layer. Each frame it projects each marker's world position into the current view, so a button sits exactly on the point it stands for (pinhole projection with the camera FOV). A marker whose direction is in view gets its button placed on it, and a marker just off-screen pins its button to the nearest screen edge. The whole layer hides while the player is walking, then reappears with `Back` when the walk ends. Clicking `Window` or `Hall` walks the player to that marker over a distance-based duration, tilts the view onto the marker's facing, and locks the camera there; `Back` walks to the desk and unlocks the look. Only the button for the spot you are already at stays visible (renamed `Back` at the window and hall), and it is itself hidden until you face the desk.

The route is not a straight line: before walking, `ViewHotspots` builds a one-time navigation grid over the classroom floor from the desks' and furniture's mesh bounds, inflates each outline by `walk_clearance`, and runs `AStar2D` between the current position and the marker. The resulting cells are then simplified into a short polyline, and `Player.walk_path()` walks that polyline at constant speed. So the camera goes around the desk clusters instead of through them, while the `ViewSpots` markers stay the only authored points. The grid covers `room_min` to `room_max`; widen those if you push a marker outside the room.

`walk_path()` rounds the polyline corners into short arcs and pre-samples a smoothed heading curve along the route. The camera turns toward that heading while walking and only eases onto the marker's authored facing near the end, which keeps the turn-around to the desk continuous instead of snapping at each corner. `WALK_CORNER_RADIUS`, `WALK_HEADING_STEP`, `WALK_HEADING_LOOK` and the two blend ranges in `_apply_walk_progress()` control how tight the arcs and the look-around are.

## Tuning

On the `Player` node:

- `pan_speed_degrees` — turn speed at the screen edge or mobile edge hitbox
- `keyboard_turn_speed` — turn speed of the `A` / `D` desktop fallback
- `yaw_limit_degrees` — how far left/right you can turn (set to 360 for free look)
- `pitch_limit_degrees` — how far up/down you can look
- `walk_speed` — metres per second used to time the walk to a clicked spot

On the `AnimationPlayer` in `Scenes/player.tscn` (there are two: `WalkPlayer` and `MotionPlayer`):

- `walk` (`WalkPlayer`) — the walk itself, one second long in the editor. `walk_progress` from 0 to 1 is keyframed with easing so the walk starts and stops smoothly; the script maps that to distance along the routed polyline. The same animation keyframes `Head:rotation`: a slight look down at the floor (about 3°) that eases in and out with the walk, plus a gentle roll/yaw sway, so the camera reads as a person holding a phone while jogging
- `run` (`MotionPlayer`) — looping step bob, keyed on `Head:position`; two soft steps per loop with small amplitude. Keep the first and last keys equal so the loop has no seam
- `breath` (`MotionPlayer`) — looping idle sway, keyed on `Head:position`
- `speed_scale` of `walk` is set from `walk_speed` and the route length, so `walk` stays one second long in the editor but plays over the real walking time
- `Head` is the node the sway and bob animate; `Camera3D` stays a child of it and only carries the player's look pitch, so the two never fight over the same property

Keep the gait subtle: amplitudes around 0.01–0.02 m for position and a few hundredths of a radian for rotation read as smooth head bob. Anything much larger starts to feel like a shaking camera rather than walking.

On the `ViewSpots` markers (`Desk`, `Window`, `Hall`):

- position — where the player stands after clicking that spot
- rotation — the direction to look (the marker's `-Z` axis)

On the `ViewHotspots` node:

- `lock_look_at_window` / `lock_look_at_hall` — freeze the view on arrival at that spot
- `hide_within_meters` — how close counts as "already at this spot"
- `start_font_size` / `move_font_size` — label size at the desk and while moving
- `label_drop_degrees` — how far below the target the 2D label hangs
- `edge_margin` — distance the labels keep from the screen edges
- `walk_clearance` — how far the route keeps from every desk/furniture outline
- `path_step` — navigation grid resolution; smaller finds tighter routes but builds slower
- `room_min` / `room_max` — the floor rectangle the grid covers
- `spot_clear_radius` — free circle around each `ViewSpots` marker, so a stand point can sit near a desk edge and still be reachable

## Night clock

The night runs from **0:00 to 6:00**. Each in-game minute lasts **2 real seconds**, so a full night is 12 real minutes. It starts when `Play` is pressed, freezes with the pause menu, and resets to 0:00 when you return to the main menu.

The time is shown on a desk-standing digital clock on the teacher's desk (`SchoolMap/Props/Decor/DigitalClock`), angled toward the player's seat. The body is an original model built in Blender (`Assets/Models/digital_clock/`, generator script `make_digital_clock.py`); the seven-segment display is drawn by `Assets/Shaders/digital_clock.gdshader` from a single `time_minutes` uniform, so it reads `0:00` through `6:00` and the colon blinks at one in-game second per real second. There is no HUD clock.

Outside, the stars and Milky Way rotate 15° per in-game hour around the celestial pole at Slovakia's latitude (about 49°N), and the moon slowly descends in the west with the `DirectionalLight3D` moonlight following it. This is a Slovak winter night in local time (CET, UTC+1), so 0:00–6:00 stays dark; a faint pre-dawn glow starts after 4:30, but at 6:00 the sun is still about 18° below the horizon (sunrise in late December is around 7:40), so there is no sunrise during the night.

## Jumpscare

Every threat gives the player a chance to turn it away with the held flashlight. Watok and Stefos set their own pace; the hall figure advances every 20 real seconds from 1:00 and attacks as soon as it reaches the door. If it gets there, the jumpscare plays inside the 3D scene, not as a picture pasted over it: `Scripts/jumpscare_camera.gd` switches to the dedicated `JumpscareCamera`, flies it to where the monster is standing and zooms in on the monster's head with a narrow field of view and a short handheld shake. The monster never moves to the player; the player's view is pulled to the monster. `Scenes/jumpscare.tscn` adds the white flash and the scream on top. When the camera hold ends, the threat reports that it escaped, `GameManager` emits `lost`, and the existing game-over screen appears over the close-up. Flashing the threat before it attacks still ends the encounter normally.

Watok is the only auto-starting threat. It never fades in: while it waits at the window it stays invisible and keeps playing outdoor footsteps from the window spawn, using the six clips in `Assets/Audio/Footsteps/watok_outside_footsteps/` (`approach_footsteps`). The footsteps are the only warning. The instant the flashlight beam touches the window the figure is fully revealed for `reveal_seconds`, then it is sent away. If it is not revealed before `life_hours` runs out, it jumpscares. After it is flashed away, `repeat_auto` schedules another appearance 0.55–1.35 in-game hours later, so it can show up several times during one night.

## Hall figure

`HallFigure` (`Scenes/Monsters/hall_figure.tscn`) uses `Scripts/hall_figure.gd` and the white silhouette texture `threat_placeholder.png`. It is always visible at the far end of the hallway from the start of the night and has no appear sound. At 1:00 it starts advancing toward the door: every `step_seconds` (20 s) it moves one step closer, over `step_count` steps, until it reaches `HallDoor` and jumpscares. Flashing it sends it back to the far end and it starts again after `retreat_seconds`. The spawn, door point, start hour, step count, step timing and flash tolerance are all exported on the node.

## Flashlight

`Scripts/flashlight.gd` keeps the beam instant on press while the handheld model eases up and lowers smoothly, with the recoil kick fading instead of snapping away. The battery starts at 100% each night and drains only while the beam is lit at `battery_drain_per_second`. Below `flicker_threshold` (20%) the beam cuts in and out at random, with shorter dark gaps and an unstable buzz from `Assets/Audio/Lights/battery_dying.ogg` the emptier the cell gets. At 0% the cell dies for the rest of the night: the beam stays dark and the switch only gives a weak dead click, but the flashlight model still draws and lowers normally, so you can pull out a dead light. `Scenes/battery_hud.tscn` shows a transparent battery icon with the current percentage in the top-left corner, coloured green, amber or red as the charge drops and reading `0% DEAD` when the cell is spent.

## Stefos

`Stefos` (`Scenes/Monsters/stefos.tscn`) uses `Scripts/stefos_ai.gd` and the `Assets/Textures/stefos.png` sprite. It is a self-managed threat, not part of the scheduled encounter list. It has exactly one spawn marker, `StefosSpawn`, in front of the whiteboard. After a random 20–75 s delay it fades in there and gives chase.

While Stefos is outside the player's camera frustum, he advances on a step timer that starts at one real second (`step_seconds`, `step_distance`), each step landing with a loud footstep. The timer gets shorter the longer he stays unflashed: every second of the encounter adds `speed_up_per_second` to his speed multiplier, up to `max_speed_multiplier`, and each new appearance resets him to base speed. The step follows an `AStar2D` grid built from the furniture and wall meshes, with each obstacle inflated by `body_radius`, so he routes around desks and cannot pass through scenery. As soon as the player looks at him the step timer resets and he holds still, so the way to survive is to flash him before the acceleration makes him impossible to outrun.

When he gets within `stop_distance` of the camera he stops and attacks immediately, with no grace window; flashing him before that with the held flashlight retreats him and sends him back to hiding for a randomized `retreat_cooldown_seconds` plus up to `retreat_cooldown_jitter_seconds`. On contact the jumpscare plays and ends the night. His `StepSound` uses the same `unit_size` as Watok's outdoor footsteps and a raised `footstep_volume_db`, so his steps carry as far as Watok's. The delays, step size, acceleration rate and cap, stop distance, retreat cooldown, fade speed, flash tolerance and navigation bounds are all exported on the `Stefos` node.

## Menu

`Scenes/menu.tscn` is a standalone scene (`CanvasLayer` → `Root` Control) built entirely from
standard nodes: a `Panel` with a `StyleBoxFlat` on the left and a `VBoxContainer` holding the
title labels, two button groups (`MainButtons` for the main menu, `PauseButtons` for pause), a
settings block and a confirmation block. Buttons are plain `Button` nodes styled by one `Theme`
sub-resource: 1 px border, no corner radius, left-aligned text, and a solid off-white fill on
hover. Behind the panel, a full-screen `RedOverlay` uses `Assets/Shaders/menu_red.gdshader` to
tint the menu camera view red and push its contrast up, so both the main menu and the pause menu
share the same look.

`Scripts/menu.gd` only switches state: it shows/hides the button groups, retitles the panel,
toggles `get_tree().paused`, and enables/disables the player's look. Signals are wired in the
scene, not in code.

The tree is paused from the first frame, so the world does not run and the camera cannot be
moved until `Play` is pressed. The menu has its own camera: `MenuCamera` in `Scenes/main.tscn`
is the current `Camera3D` while the menu is up. The `Player` instance starts hidden and with
`process_mode = DISABLED`, and its `Camera3D` is not current, so the player is not loaded into
the game until `Play`. Audio players are switched to `PROCESS_MODE_ALWAYS` so menu music can
keep playing while the tree is paused. The main menu and pause menu mute the `Game` bus and set
`stream_paused` on every gameplay stream, so all in-game sound freezes while either menu is open
and resumes with `Play` or `Resume`.

`Play` unpauses the tree, makes the player's camera current and hands control to the player.
`Esc` pauses and shows `Resume` / `Settings` / `Main Menu`, but it does **not** touch the camera:
the player stays loaded and the paused frame stays on screen. Only the main menu uses
`MenuCamera`; `Esc` again resumes.

`Main Menu` swaps the buttons for a `Return to Main Menu?` confirmation with `Cancel` and
`Return`; `Cancel` (or `Esc`) goes back to the pause menu, `Return` frees the player and restores
`MenuCamera`.

`Settings` opens the settings rows in place of the buttons (`Quality`, `Display`, `Anti-Aliasing`), from
either the main menu or the pause menu, and `Back` returns to whichever one opened it.

- **Quality** — `Mobile` / `Laptop` / `PC` / `Custom`. On Android the default is `Mobile`; on
  desktop it is `PC`. Picking a preset applies the whole bundle immediately and updates every
  option row below it. The individual rows are always shown: render scale, frame-rate cap,
  shadows, glow, fog, reflections, sky detail and debanding. Changing any
  individual option switches the preset to `Custom` while keeping the other values.
  `Reflections` enables screen-space reflections, reflected sky light and specular light
  highlights on desktop; turning it off removes all three. It is always off on Android, where
  the mobile renderer has no SSR support.
- **Display** — `Windowed` / `Borderless`, also toggled by `F11` at any time (the
  `toggle_fullscreen` input action in `project.godot`); the dropdown follows the key. Hidden on
  Android, where the app is always fullscreen.
- **Anti-aliasing** — `Off` / `FXAA` / `SMAA` / `MSAA` / `TAA`. Selecting `MSAA` reveals a
  `Samples` row (`2X` / `4X` / `8X`); every other mode hides that row. `TAA` and `8X` are
  disabled on Android.

Presets bundle viewport 3D scaling, `Engine.max_fps`, directional/omni/flashlight shadows and
shadow-atlas size, glow and fog, screen-space reflections, sky radiance plus the sky shader's
`simple_sky` fast path, and debanding. `Mobile` runs at 70% render scale, caps at 30 fps, keeps
only low-resolution directional shadows and the cheap sky, and turns glow and reflections off.

Settings are written to `user://settings.cfg` whenever they change and read back at boot
(`_load_settings`, `_save_settings`), so the preset, custom values, display mode, AA mode and
MSAA sample count survive a restart.

## Rendering

`Scripts/render_optimizer.gd` trims the frame at startup. Godot already frustum-culls anything
outside the camera, so the work it removes is the rest: the ceiling light housings and the large
furniture no longer cast shadows, which stops them being drawn into every shadow map even when
their shadows are not visible, and the `Exterior` and `Architecture/Hallway` groups are hidden
entirely once they fall behind the player. The exterior vegetation, fence, desks, chairs,
lockers and stationery are also batched into `MultiMeshInstance3D` nodes, so repeated props
cost one draw call per mesh/material pair. Tune `shadowless_groups`, `batch_groups`,
`view_cull_groups` and `view_cull_angle_degrees` on the `Main` node to change what is skipped.

## Night outside

The two classroom windows are real openings in the left wall with frames, mullions,
transparent glass, and light CC0 curtain panels hanging from rods on both sides
(`Assets/Models/curtains/`, from the Polygonal Mind CA World pack). Outside there is a
moonlit forest ground, a wrought-iron fence with a cast-iron gate, crossed-plane conifers
behind the fence (`Exterior/Forest/ConifersR*`) and about 120 crossed grass cards scattered across the yard
(`Exterior/Forest/GroundCover`). The grass cards and the conifers are two quads crossed in
an X with an alpha-scissored texture, so they stay cheap and read from every angle.
`Assets/map.tscn` holds four staggered rows of those conifers as `MultiMeshInstance3D`
nodes behind the fence plus two long forest-silhouette planes behind them, so the whole
horizon is a continuous forest and no 3D tree models are used anywhere. The
night sky is a procedural star field drawn by `Assets/Shaders/night_sky.gdshader` (gradient,
faint Milky Way band, thousands of stars and the moon, all tweakable through its uniforms on
the `Sky` material). The moon disc is sampled from a real lunar photograph
(`Assets/Textures/moon.jpg`) through the `moon_texture` uniform instead of being drawn as a
flat disc, so it shows actual maria and craters. It hangs high above the tree line (about
38° at midnight, descending toward the fence) and is visible through the top of the
windows (`moon_direction` on the material, `MOON_START_AZIMUTH` / `MOON_START_ALTITUDE`
in `Scripts/night_clock.gd`). A faint neutral-white
`DirectionalLight3D` (`Lights/Moonlight`) provides the top-down moonlight, while the night
environment itself stays almost black instead of blue.

The glass panes are colourless and almost fully transparent (`MatGlass`, alpha 0.06), so the
windows read as open holes rather than a blue film.

Night ambience is played by three `AudioStreamPlayer3D` nodes under `Audio` in
`Assets/map.tscn`: two just outside the windows and one deeper in the forest. Adjust
their `volume_db`, `unit_size` and `max_distance` to taste.

## Mobile

`project.godot` switches the renderer to `mobile` on mobile devices and enables
`textures/vram_compression/import_etc2_astc`, so the same scene runs on Android without a
Forward+ feature set. The `Android` preset in `export_presets.cfg` targets `arm64-v8a`,
enables immersive fullscreen and exports to `build/5-nights-at-sose.apk`.

On launch `QualitySettings` detects `OS.has_feature("mobile")` and starts on the `Mobile`
preset (70% render scale, 30 fps cap, low shadows, no glow, simple sky, reflections
off). Touch drag replaces the cursor-position pan, and the UI layer adds `FLASHLIGHT`, `PAUSE`
and the battery readout; Android's back gesture is routed through the menu's normal back handling. The
`Settings` menu remains reachable from the pause screen, so a device that can handle more can
switch to `Laptop`, `PC` or `Custom` and the choice is remembered in `user://settings.cfg`.

Texture imports are capped at 1K/2K as authored; when the project is next opened in the editor,
Godot reimports them with the ETC2/ASTC VRAM format because of the project setting.

## Building

The three release presets in `export_presets.cfg` are `Android` (arm64), `Linux` (x86_64) and `Windows` (x86_64). With the Godot 4.7 export templates installed:

```bash
godot --headless --path . --export-release "Linux" build/5-nights-at-sose.x86_64
godot --headless --path . --export-release "Windows" build/5-nights-at-sose.exe
godot --headless --path . --export-release "Android" build/5-nights-at-sose.apk
```

The Android export needs the Android SDK, a JDK and a keystore. Set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` to sign the APK. `.github/workflows/release.yml` builds all three on every `v*` tag and attaches them to the GitHub release.

## Not implemented yet

- Doors, security cameras and extra character/event audio
- Walking collision with the walls: the route already steers around desks and furniture, but the room walls themselves are not in the navigation grid yet
