extends Sprite3D

const JumpscareCamera := preload("res://Scripts/jumpscare_camera.gd")

signal started
signal defeated
signal escaped

enum State { DORMANT, HIDING, ROAMING, JUMPSCARE }

const FLASH_SAMPLES := [0.35, 0.75, 1.15, 1.55, 1.95]
const FOOTSTEPS := [
	preload("res://Assets/Audio/Footsteps/footstep_stone_1.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_2.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_3.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_4.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_5.ogg"),
]

@export var clock_path: NodePath = ^"../NightClock"
@export var spawn_spot_path: NodePath = ^"../StefosSpawn"
@export var path_hitboxes_path: NodePath = ^"../SchoolMap/PathHitboxes"
@export var display_name: String = "Stefos"
@export var appear_sound: AudioStream
@export var flash_sound: AudioStream
@export_range(2.0, 120.0, 0.5) var first_delay_seconds: float = 20.0
@export_range(0.0, 120.0, 0.5) var first_delay_jitter_seconds: float = 55.0
@export_range(0.25, 5.0, 0.05) var step_seconds: float = 1.0
@export_range(0.2, 3.0, 0.05) var step_distance: float = 0.9
@export_range(0.05, 1.0, 0.01) var move_seconds: float = 0.28
@export_range(-40.0, 12.0, 0.5) var footstep_volume_db: float = 4.0
@export_range(0.5, 5.0, 0.05) var stop_distance: float = 1.5
@export_range(0.0, 15.0, 0.5) var jumpscare_grace_seconds: float = 0.0
@export_range(1.0, 60.0, 0.5) var retreat_cooldown_seconds: float = 15.0
@export_range(0.0, 120.0, 0.5) var retreat_cooldown_jitter_seconds: float = 30.0
@export_range(0.05, 2.0, 0.01) var fade_seconds: float = 0.35
@export_range(0.0, 1.0, 0.01) var peak_alpha: float = 1.0
@export_range(0.0, 0.2, 0.001) var sway_height: float = 0.014
@export_range(0.1, 4.0, 0.05) var sway_speed: float = 0.8
@export_range(0.0, 0.2, 0.001) var breathe_scale: float = 0.006
@export_range(0.05, 1.0, 0.01) var body_radius: float = 0.4
@export_range(0.1, 1.0, 0.01) var grid_cell: float = 0.25
@export var grid_min: Vector2 = Vector2(-5.6, -4.6)
@export var grid_max: Vector2 = Vector2(14.8, 4.6)
@export_range(1.0, 20.0, 0.5) var flash_max_distance: float = 12.0
@export_range(0.0, 15.0, 0.5) var flash_angle_slack: float = 5.0
@export_range(0.01, 2.0, 0.01) var flash_seconds: float = 0.3
@export_range(0.5, 10.0, 0.1) var flash_fade_speed: float = 4.0
@export_range(0.0, 1.0, 0.01) var speed_up_per_second: float = 0.15
@export_range(1.0, 10.0, 0.1) var max_speed_multiplier: float = 4.0
@export_range(0.05, 1.0, 0.01) var min_step_seconds: float = 0.2
@export_range(0.03, 1.0, 0.01) var min_move_seconds: float = 0.1

@onready var _appear_player: AudioStreamPlayer3D = $AppearSound
@onready var _footstep_player: AudioStreamPlayer3D = $StepSound
@onready var _flash_player: AudioStreamPlayer3D = get_node_or_null("FlashSound")
@onready var _hide_timer: Timer = $HideTimer

var _clock: Node = null
var _spawn: Node3D = null
var _base_y: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _state: State = State.DORMANT
var _step_timer: float = 0.0
var _roam_elapsed: float = 0.0
var _grace_timer: float = -1.0
var _fade: float = 0.0
var _fade_target: float = 0.0
var _flash_exposure: float = 0.0
var _flashlight: Node = null
var _phase: float = 0.0
var _moving: bool = false
var _move_elapsed: float = 0.0
var _move_from: Vector3 = Vector3.ZERO
var _move_to: Vector3 = Vector3.ZERO
var _obstacles: Array[Rect2] = []
var _astar: AStarGrid2D = null
var _cols: int = 0
var _rows: int = 0


func _ready() -> void:
	_clock = get_node_or_null(clock_path)
	_spawn = get_node_or_null(spawn_spot_path)
	_base_scale = scale
	_place_at_spawn()
	if appear_sound != null:
		_appear_player.stream = appear_sound
	if _flash_player != null:
		_flash_player.stream = flash_sound
		_flash_player.max_distance = 40.0
	_hide_timer.timeout.connect(_appear)
	_build_navigation()
	if _clock != null:
		if _clock.has_signal("night_started"):
			_clock.night_started.connect(_on_night_started)
		if _clock.has_signal("night_finished"):
			_clock.night_finished.connect(_on_night_finished)
	_on_night_started()


func _physics_process(delta: float) -> void:
	if _clock == null:
		return
	_update_fade(delta)
	if _state != State.ROAMING:
		if _fade <= 0.001 and _fade_target <= 0.0:
			set_physics_process(false)
		return
	_roam_elapsed += delta
	_animate(delta)
	_update_flash(delta)
	_update_move(delta)
	if _distance_to_player() <= stop_distance:
		if _grace_timer < 0.0:
			_grace_timer = jumpscare_grace_seconds
		_grace_timer -= delta
		if _grace_timer <= 0.0:
			_begin_jumpscare()
		return
	_grace_timer = -1.0
	var interval := _step_interval()
	if _is_seen():
		_step_timer = interval
	else:
		_step_timer -= delta
	if not _moving and _step_timer <= 0.0:
		_step_timer = interval
		_advance_toward_player()


func _on_night_started() -> void:
	_state = State.HIDING
	_place_at_spawn()
	_fade = 0.0
	_fade_target = 0.0
	_flash_exposure = 0.0
	_phase = 0.0
	_moving = false
	_step_timer = step_seconds
	_roam_elapsed = 0.0
	_grace_timer = -1.0
	_hide_timer.start(first_delay_seconds + randf_range(0.0, first_delay_jitter_seconds))
	_stop_flash_sound()
	_apply_alpha()
	set_physics_process(false)


func _on_night_finished() -> void:
	_state = State.DORMANT
	_fade_target = 0.0
	_moving = false
	_hide_timer.stop()
	_stop_flash_sound()
	visible = false
	set_physics_process(false)


func _appear() -> void:
	if _spawn == null:
		return
	set_physics_process(true)
	_hide_timer.stop()
	_state = State.ROAMING
	global_position = _spawn.global_position
	reset_physics_interpolation()
	_base_y = position.y
	_fade = 0.0
	_fade_target = 1.0
	_flash_exposure = 0.0
	_phase = 0.0
	_moving = false
	_step_timer = step_seconds
	_roam_elapsed = 0.0
	_grace_timer = -1.0
	_play_footstep(footstep_volume_db)
	_stop_flash_sound()
	if _appear_player.stream != null:
		_appear_player.play()
	started.emit()


func _retreat() -> void:
	if _state == State.HIDING or _state == State.DORMANT or _state == State.JUMPSCARE:
		return
	_state = State.HIDING
	_fade_target = 0.0
	_flash_exposure = 0.0
	_moving = false
	_roam_elapsed = 0.0
	_grace_timer = -1.0
	_hide_timer.start(retreat_cooldown_seconds + randf_range(0.0, retreat_cooldown_jitter_seconds))
	_play_flash_sound()
	defeated.emit()


func _begin_jumpscare() -> void:
	if _state == State.JUMPSCARE or _state == State.DORMANT:
		return
	_state = State.JUMPSCARE
	_fade = 1.0
	_fade_target = 1.0
	_apply_alpha()
	var overlay := get_tree().get_first_node_in_group("jumpscare")
	if overlay != null and overlay.has_method("flash"):
		overlay.flash()
	await JumpscareCamera.run(self, get_viewport().get_camera_3d())
	_moving = false
	set_physics_process(false)
	escaped.emit()


func _advance_toward_player() -> void:
	var points := _path_to_player()
	var destination := global_position
	if points.is_empty():
		destination = _direct_step()
	else:
		destination = _sample_path(points)
	if destination.distance_to(global_position) <= 0.001:
		return
	_move_from = global_position
	_move_to = destination
	_move_elapsed = 0.0
	_moving = true
	_play_footstep(footstep_volume_db)


func _update_move(delta: float) -> void:
	if not _moving:
		return
	_move_elapsed += delta
	var duration := maxf(move_seconds / _speed_multiplier(), min_move_seconds)
	var ratio := clampf(_move_elapsed / duration, 0.0, 1.0)
	global_position = _move_from.lerp(_move_to, smoothstep(0.0, 1.0, ratio))
	if ratio >= 1.0:
		global_position = _move_to
		_moving = false


func _speed_multiplier() -> float:
	return minf(1.0 + _roam_elapsed * speed_up_per_second, max_speed_multiplier)


func _step_interval() -> float:
	return maxf(step_seconds / _speed_multiplier(), min_step_seconds)


func _path_to_player() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if _astar == null:
		return points
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return points
	var from_id := _closest_id(Vector2(global_position.x, global_position.z))
	var to_id := _closest_id(Vector2(camera.global_position.x, camera.global_position.z))
	if from_id.x < 0 or to_id.x < 0:
		return points
	for point in _astar.get_point_path(from_id, to_id):
		points.append(Vector3(point.x, _base_y, point.y))
	return points


func _sample_path(points: Array[Vector3]) -> Vector3:
	var cursor := global_position
	var left := step_distance
	for point in points:
		var flat := Vector3(point.x, _base_y, point.z)
		var dx := flat.x - cursor.x
		var dz := flat.z - cursor.z
		var distance := sqrt(dx * dx + dz * dz)
		if distance <= 0.001:
			continue
		if distance >= left:
			return Vector3(cursor.x + dx / distance * left, _base_y, cursor.z + dz / distance * left)
		left -= distance
		cursor = flat
	return cursor


func _direct_step() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return global_position
	var delta := camera.global_position - global_position
	delta.y = 0.0
	if delta.length() <= 0.001:
		return global_position
	var direction := delta.normalized()
	for degrees in [0.0, 18.0, -18.0, 36.0, -36.0, 54.0, -54.0, 72.0, -72.0, 90.0, -90.0]:
		var candidate := global_position + direction.rotated(Vector3.UP, deg_to_rad(degrees)) * step_distance
		candidate.y = _base_y
		if _point_clear(candidate):
			return candidate
	return global_position


func _point_clear(point: Vector3) -> bool:
	if point.x < grid_min.x or point.x > grid_max.x:
		return false
	if point.z < grid_min.y or point.z > grid_max.y:
		return false
	for index in 4:
		var sample := global_position.lerp(point, float(index) / 3.0)
		if _point_blocked(Vector2(sample.x, sample.z)):
			return false
	return true


func _distance_to_player() -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return INF
	return global_position.distance_to(camera.global_position)


func _is_seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	return camera.is_position_in_frustum(global_position + Vector3(0.0, 0.9, 0.0))


func _update_flash(delta: float) -> void:
	if _fade < 0.4:
		return
	var flashlight := _get_flashlight()
	if flashlight == null or not flashlight.has_method("is_on") or not flashlight.is_on():
		_flash_exposure = maxf(0.0, _flash_exposure - delta * 2.0)
		return
	if _is_lit(flashlight):
		_flash_exposure += delta
		if _flash_exposure >= flash_seconds:
			_retreat()
	else:
		_flash_exposure = maxf(0.0, _flash_exposure - delta * 2.0)


func _stop_flash_sound() -> void:
	if _flash_player != null:
		_flash_player.stop()


func _play_flash_sound() -> void:
	if _flash_player != null and _flash_player.stream != null:
		_flash_player.play()


func _get_flashlight() -> Node:
	if _flashlight == null or not is_instance_valid(_flashlight):
		_flashlight = get_tree().get_first_node_in_group("flashlight")
	return _flashlight


func _is_lit(flashlight: Node) -> bool:
	if not flashlight.has_method("get_beam"):
		return false
	var beam := flashlight.get_beam() as SpotLight3D
	if beam == null or not beam.visible:
		return false
	var camera := get_viewport().get_camera_3d()
	var max_distance := flash_max_distance
	if camera != null and camera.global_position.distance_squared_to(global_position) > max_distance * max_distance:
		return false
	var forward := -beam.global_basis.z
	var min_dot := cos(deg_to_rad(beam.spot_angle * 0.5 + flash_angle_slack))
	var beam_position := beam.global_position
	var max_distance_squared := max_distance * max_distance
	var beam_range_squared := beam.spot_range * beam.spot_range
	for sample_y in FLASH_SAMPLES:
		var to_focus := global_position + Vector3(0.0, sample_y, 0.0) - beam_position
		var distance_squared := to_focus.length_squared()
		if distance_squared <= 0.000001 or distance_squared > max_distance_squared:
			continue
		if distance_squared > beam_range_squared:
			continue
		if forward.dot(to_focus / sqrt(distance_squared)) >= min_dot:
			return true
	return false


func _update_fade(delta: float) -> void:
	_fade = move_toward(_fade, _fade_target, delta / maxf(fade_seconds, 0.01))
	_apply_alpha()


func _apply_alpha() -> void:
	var alpha := clampf(_fade, 0.0, 1.0) * peak_alpha
	if not is_equal_approx(modulate.a, alpha):
		modulate.a = alpha
	var shown := _fade > 0.001
	if visible != shown:
		visible = shown


func _animate(delta: float) -> void:
	if _fade <= 0.001:
		position.y = _base_y
		scale = _base_scale
		return
	_phase += delta * sway_speed
	position.y = _base_y + sin(_phase) * sway_height
	var breath := 1.0 + sin(_phase * 0.73) * breathe_scale
	scale = Vector3(_base_scale.x * breath, _base_scale.y, _base_scale.z)


func _place_at_spawn() -> void:
	if _spawn != null:
		global_position = _spawn.global_position
		reset_physics_interpolation()
	_base_y = position.y


func _play_footstep(volume_db: float) -> void:
	if _footstep_player == null:
		return
	_footstep_player.stream = FOOTSTEPS[randi() % FOOTSTEPS.size()]
	_footstep_player.pitch_scale = randf_range(0.82, 0.98)
	_footstep_player.volume_db = volume_db
	_footstep_player.play()


func _build_navigation() -> void:
	_obstacles.clear()
	var hitboxes := get_node_or_null(path_hitboxes_path)
	if hitboxes != null and hitboxes.has_method("get_rects"):
		for rect in hitboxes.get_rects():
			_obstacles.append(rect.grow(body_radius))
	_build_grid()


func _point_blocked(point: Vector2) -> bool:
	for obstacle in _obstacles:
		if obstacle.has_point(point):
			return true
	return false


func _build_grid() -> void:
	_cols = int(round((grid_max.x - grid_min.x) / grid_cell)) + 1
	_rows = int(round((grid_max.y - grid_min.y) / grid_cell)) + 1
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _cols, _rows)
	_astar.cell_size = Vector2(grid_cell, grid_cell)
	_astar.offset = grid_min
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for z in _rows:
		for x in _cols:
			if _point_blocked(_cell_center(x, z)):
				_astar.set_point_solid(Vector2i(x, z), true)
	_astar.update()


func _cell_center(x: int, z: int) -> Vector2:
	return Vector2(grid_min.x + float(x) * grid_cell, grid_min.y + float(z) * grid_cell)


func _closest_id(point: Vector2) -> Vector2i:
	var center := Vector2i(
		roundi((point.x - grid_min.x) / grid_cell),
		roundi((point.y - grid_min.y) / grid_cell)
	)
	for radius in range(0, maxi(_cols, _rows)):
		for z in range(center.y - radius, center.y + radius + 1):
			for x in range(center.x - radius, center.x + radius + 1):
				if maxi(absi(x - center.x), absi(z - center.y)) != radius:
					continue
				var cell := Vector2i(x, z)
				if _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell):
					return cell
	return Vector2i(-1, -1)
