extends Sprite3D

@export var clock_path: NodePath = ^"../NightClock"
@export var spawn_spot_path: NodePath = ^"../WindowSpawn"
@export_range(0.0, 6.0, 0.01) var appear_hour: float = 1.0
@export_range(0.0, 6.0, 0.01) var leave_hour: float = 1.5
@export_range(0.0, 6.0, 0.01) var spawn_latest_hour: float = 1.46
@export_range(0.001, 0.1, 0.001) var fade_hours: float = 0.012
@export_range(0.0, 1.0, 0.01) var peak_alpha: float = 0.92
@export_range(0.0, 0.2, 0.001) var sway_height: float = 0.014
@export_range(0.1, 4.0, 0.05) var sway_speed: float = 0.8
@export_range(0.0, 0.2, 0.001) var breathe_scale: float = 0.006
@export_range(1.0, 20.0, 0.5) var flash_max_distance: float = 5.0
@export_range(0.0, 15.0, 0.5) var flash_angle_slack: float = 4.0
@export_range(0.01, 2.0, 0.01) var flash_seconds: float = 0.25
@export_range(0.5, 10.0, 0.1) var flash_fade_speed: float = 4.0

const FLASH_SAMPLES := [0.35, 0.75, 1.15, 1.55, 1.95]

var _clock: Node = null
var _spawn_spot: Node3D = null
var _base_y: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _phase: float = 0.0
var _spawn_hour: float = 1.0
var _flash_exposure: float = 0.0
var _flash_fade: float = 1.0
var _flashed: bool = false


func _ready() -> void:
	_clock = get_node_or_null(clock_path)
	_spawn_spot = get_node_or_null(spawn_spot_path)
	_base_scale = scale
	_place_at_spawn()
	if _clock != null and _clock.has_signal("night_started"):
		_clock.night_started.connect(_on_night_started)
	_roll_spawn()
	modulate.a = 0.0
	visible = false


func _process(delta: float) -> void:
	var hours := 0.0
	if _clock != null:
		hours = float(_clock.get("time_hours"))
	var amount := 0.0
	if not _flashed:
		var spawn_end := minf(_spawn_hour + fade_hours, leave_hour)
		var appear := smoothstep(_spawn_hour, spawn_end, hours)
		var leave := 1.0 - smoothstep(leave_hour - fade_hours, leave_hour, hours)
		amount = minf(appear, leave)
	if _flashed:
		_flash_fade = move_toward(_flash_fade, 0.0, delta * flash_fade_speed)
		amount = _flash_fade
	modulate.a = amount * peak_alpha
	visible = amount > 0.001
	if not visible:
		_phase = 0.0
		position.y = _base_y
		scale = _base_scale
		return
	if not _flashed:
		_update_flash(delta)
	_phase += delta * sway_speed
	position.y = _base_y + sin(_phase) * sway_height
	var breath := 1.0 + sin(_phase * 0.73) * breathe_scale
	scale = Vector3(_base_scale.x * breath, _base_scale.y, _base_scale.z)


func _on_night_started() -> void:
	scale = _base_scale
	_place_at_spawn()
	_roll_spawn()
	_flash_exposure = 0.0
	_flash_fade = 1.0
	_flashed = false
	modulate.a = 0.0
	visible = false


func _roll_spawn() -> void:
	var latest := clampf(spawn_latest_hour, appear_hour, leave_hour - fade_hours)
	_spawn_hour = randf_range(appear_hour, latest)


func _place_at_spawn() -> void:
	if _spawn_spot != null:
		global_position = _spawn_spot.global_position
	_base_y = position.y


func _update_flash(delta: float) -> void:
	var flashlight := get_tree().get_first_node_in_group("flashlight")
	if flashlight == null or not flashlight.has_method("is_on") or not flashlight.is_on():
		_flash_exposure = maxf(0.0, _flash_exposure - delta * 2.0)
		return
	if _is_lit(flashlight):
		_flash_exposure += delta
		if _flash_exposure >= flash_seconds:
			_flash_away()
	else:
		_flash_exposure = maxf(0.0, _flash_exposure - delta * 2.0)


func _is_lit(flashlight: Node) -> bool:
	if not flashlight.has_method("get_beam"):
		return false
	var beam := flashlight.get_beam() as SpotLight3D
	if beam == null or not beam.visible:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(global_position) > flash_max_distance:
		return false
	var forward := -beam.global_basis.z
	var max_angle := deg_to_rad(beam.spot_angle * 0.5 + flash_angle_slack)
	for sample_y in FLASH_SAMPLES:
		var focus := global_position + Vector3(0.0, sample_y, 0.0)
		var to_focus := focus - beam.global_position
		var distance := to_focus.length()
		if distance <= 0.001 or distance > flash_max_distance or distance > beam.spot_range:
			continue
		var direction := to_focus / distance
		if forward.angle_to(direction) <= max_angle:
			return true
	return false


func _flash_away() -> void:
	_flashed = true
	_flash_exposure = 0.0
	_flash_fade = clampf(modulate.a / maxf(peak_alpha, 0.001), 0.0, 1.0)
