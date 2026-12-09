extends Sprite3D

const JumpscareCamera := preload("res://Scripts/jumpscare_camera.gd")
const FLASH_SAMPLES := [0.35, 0.75, 1.15, 1.55, 1.95]

signal escaped

@export var clock_path: NodePath = ^"../NightClock"
@export var spawn_spot_path: NodePath = ^"../HallSpawn"
@export var door_spot_path: NodePath = ^"../HallDoor"
@export var display_name: String = "The hall figure"
@export_range(0.0, 6.0, 0.01) var start_hour: float = 1.0
@export_range(1.0, 120.0, 0.5) var step_seconds: float = 20.0
@export_range(1, 16, 1) var step_count: int = 6
@export_range(0.0, 120.0, 0.5) var retreat_seconds: float = 20.0
@export_range(1, 5, 1) var flashes_to_retreat: int = 2
@export_range(0.0, 1.0, 0.01) var peak_alpha: float = 1.0
@export_range(1.0, 20.0, 0.5) var flash_max_distance: float = 12.0
@export_range(0.0, 15.0, 0.5) var flash_angle_slack: float = 5.0

@onready var _step_timer: Timer = $StepTimer
@onready var _resume_timer: Timer = $ResumeTimer

var _clock: Node = null
var _spawn: Node3D = null
var _door: Node3D = null
var _base_y: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _step_index: int = 0
var _advancing: bool = false
var _waiting: bool = false
var _resolved: bool = false
var _jumpscaring: bool = false
var _flash_count: int = 0
var _flash_latched: bool = false
var _flashlight: Node = null


func _ready() -> void:
	_clock = get_node_or_null(clock_path)
	_spawn = get_node_or_null(spawn_spot_path)
	_door = get_node_or_null(door_spot_path)
	_base_scale = scale
	_step_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_resume_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_step_timer.timeout.connect(_on_step_timer_timeout)
	_resume_timer.timeout.connect(_on_resume_timer_timeout)
	if _clock != null:
		if _clock.has_signal("night_started"):
			_clock.night_started.connect(_on_night_started)
		if _clock.has_signal("night_finished"):
			_clock.night_finished.connect(_on_night_finished)
	_on_night_started()


func _physics_process(_delta: float) -> void:
	if _jumpscaring:
		return
	if _resolved:
		return
	if _waiting:
		_update_wait_visual()
		return
	_update_flash()
	if _resolved or _advancing or _waiting:
		return
	if _clock == null or not bool(_clock.get("running")):
		return
	if float(_clock.get("time_hours")) < start_hour:
		return
	_begin_advance()


func _on_night_started() -> void:
	_step_timer.stop()
	_resume_timer.stop()
	_resolved = false
	_jumpscaring = false
	_advancing = false
	_waiting = false
	_step_index = 0
	_flash_count = 0
	_flash_latched = false
	_place_at_spawn()
	_hide()
	set_physics_process(true)


func _on_night_finished() -> void:
	_step_timer.stop()
	_resume_timer.stop()
	_resolved = true
	_jumpscaring = false
	_advancing = false
	_waiting = false
	_hide()
	set_physics_process(false)


func _begin_advance() -> void:
	_advancing = true
	_take_step()
	if not _resolved:
		_step_timer.start(step_seconds)


func _take_step() -> void:
	if _spawn == null or _door == null:
		return
	_step_index += 1
	var ratio := clampf(float(_step_index) / float(maxi(step_count, 1)), 0.0, 1.0)
	global_position = _spawn.global_position.lerp(_door.global_position, ratio)
	reset_physics_interpolation()
	if _step_index >= step_count:
		_begin_jumpscare()


func _on_step_timer_timeout() -> void:
	if _resolved or _jumpscaring:
		return
	_take_step()


func _on_resume_timer_timeout() -> void:
	_waiting = false
	_hide_visual()
	if _resolved or _jumpscaring:
		return
	if _clock == null or not bool(_clock.get("running")):
		return
	if float(_clock.get("time_hours")) < start_hour:
		return
	_begin_advance()


func _update_flash() -> void:
	var flashlight := _get_flashlight()
	if flashlight == null or not flashlight.has_method("is_on") or not flashlight.is_on() or not _is_lit(flashlight):
		_flash_latched = false
		_hide_visual()
		return
	_show_visual()
	if _flash_latched:
		return
	_flash_latched = true
	_flash_count += 1
	if _flash_count >= flashes_to_retreat:
		_retreat()


func _update_wait_visual() -> void:
	var flashlight := _get_flashlight()
	if flashlight != null and flashlight.has_method("is_on") and flashlight.is_on():
		_show_visual()
	else:
		_hide_visual()


func _show_visual() -> void:
	if not visible:
		visible = true
	if not is_equal_approx(modulate.a, peak_alpha):
		modulate.a = peak_alpha


func _hide_visual() -> void:
	if visible:
		visible = false
	if modulate.a != 0.0:
		modulate.a = 0.0


func _retreat() -> void:
	if _jumpscaring or _resolved:
		return
	_flash_count = 0
	_flash_latched = false
	_advancing = false
	_waiting = true
	_step_index = 0
	_step_timer.stop()
	_place_at_spawn()
	_show_visual()
	_resume_timer.start(retreat_seconds)


func _begin_jumpscare() -> void:
	if _jumpscaring or _resolved:
		return
	_jumpscaring = true
	_resolved = true
	_advancing = false
	_waiting = false
	_step_timer.stop()
	_resume_timer.stop()
	modulate.a = peak_alpha
	visible = true
	var overlay := get_tree().get_first_node_in_group("jumpscare")
	if overlay != null and overlay.has_method("flash"):
		overlay.flash()
	await JumpscareCamera.run(self, get_viewport().get_camera_3d())
	_jumpscaring = true
	set_physics_process(false)
	escaped.emit()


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


func _hide() -> void:
	visible = false
	modulate.a = 0.0
	position.y = _base_y
	scale = _base_scale


func _place_at_spawn() -> void:
	if _spawn == null:
		_base_y = position.y
		return
	global_position = _spawn.global_position
	reset_physics_interpolation()
	_base_y = position.y
