extends Sprite3D

const JumpscareCamera := preload("res://Scripts/jumpscare_camera.gd")

signal defeated
signal escaped

const FLASH_SAMPLES := [0.35, 0.75, 1.15, 1.55, 1.95]

@export var clock_path: NodePath = ^"../NightClock"
@export var spawn_spot_path: NodePath = ^"../HallSpawn"
@export var door_spot_path: NodePath = ^"../HallDoor"
@export_range(0.0, 6.0, 0.01) var start_hour: float = 1.0
@export_range(1.0, 120.0, 0.5) var step_seconds: float = 20.0
@export_range(1, 16, 1) var step_count: int = 6
@export_range(0.1, 5.0, 0.05) var move_seconds: float = 1.1
@export_range(0.0, 120.0, 0.5) var retreat_seconds: float = 20.0
@export_range(0.0, 1.0, 0.01) var peak_alpha: float = 1.0
@export_range(0.0, 0.2, 0.001) var sway_height: float = 0.014
@export_range(0.1, 4.0, 0.05) var sway_speed: float = 0.8
@export_range(1.0, 20.0, 0.5) var flash_max_distance: float = 12.0
@export_range(0.0, 15.0, 0.5) var flash_angle_slack: float = 5.0
@export_range(0.01, 2.0, 0.01) var flash_seconds: float = 0.25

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
var _moving: bool = false
var _resolved: bool = false
var _jumpscaring: bool = false
var _flash_exposure: float = 0.0
var _flashlight: Node = null
var _phase: float = 0.0
var _move_tween: Tween = null


func _ready() -> void:
	_clock = get_node_or_null(clock_path)
	_spawn = get_node_or_null(spawn_spot_path)
	_door = get_node_or_null(door_spot_path)
	_base_scale = scale
	_step_timer.timeout.connect(_on_step_timer_timeout)
	_resume_timer.timeout.connect(_on_resume_timer_timeout)
	if _clock != null:
		if _clock.has_signal("night_started"):
			_clock.night_started.connect(_on_night_started)
		if _clock.has_signal("night_finished"):
			_clock.night_finished.connect(_on_night_finished)
	_on_night_started()


func _process(delta: float) -> void:
	if _jumpscaring:
		return
	if _moving:
		return
	_animate(delta)
	_update_flash(delta)
	if _resolved or _waiting or _advancing:
		return
	if _clock == null or not bool(_clock.get("running")):
		return
	if float(_clock.get("time_hours")) < start_hour:
		return
	_begin_advance()


func _on_night_started() -> void:
	_stop_tween()
	_step_timer.stop()
	_resume_timer.stop()
	_resolved = false
	_jumpscaring = false
	_advancing = false
	_waiting = false
	_moving = false
	_step_index = 0
	_flash_exposure = 0.0
	_phase = 0.0
	_place_at_spawn()
	modulate.a = peak_alpha
	visible = true
	set_process(true)


func _on_night_finished() -> void:
	_stop_tween()
	_step_timer.stop()
	_resume_timer.stop()
	_resolved = true
	_jumpscaring = false
	_advancing = false
	_waiting = false
	_moving = false
	visible = false
	set_process(false)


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
	var target := _spawn.global_position.lerp(_door.global_position, ratio)
	_moving = true
	_stop_tween()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "global_position", target, move_seconds)
	_move_tween.tween_callback(_on_move_finished)


func _on_move_finished() -> void:
	_moving = false
	if _step_index >= step_count:
		_begin_jumpscare()


func _on_step_timer_timeout() -> void:
	if _resolved or _jumpscaring:
		return
	_take_step()


func _on_resume_timer_timeout() -> void:
	_waiting = false
	if _resolved or _jumpscaring:
		return
	if _clock == null or not bool(_clock.get("running")):
		return
	if float(_clock.get("time_hours")) < start_hour:
		return
	_begin_advance()


func _update_flash(delta: float) -> void:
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


func _retreat() -> void:
	if _jumpscaring or _resolved:
		return
	_flash_exposure = 0.0
	_advancing = false
	_waiting = true
	_moving = false
	_step_index = 0
	_stop_tween()
	_step_timer.stop()
	_place_at_spawn()
	modulate.a = peak_alpha
	visible = true
	_resume_timer.start(retreat_seconds)
	defeated.emit()


func _begin_jumpscare() -> void:
	if _jumpscaring or _resolved:
		return
	_jumpscaring = true
	_resolved = true
	_advancing = false
	_waiting = false
	_moving = false
	_step_timer.stop()
	_resume_timer.stop()
	_stop_tween()
	modulate.a = peak_alpha
	visible = true
	var overlay := get_tree().get_first_node_in_group("jumpscare")
	if overlay != null and overlay.has_method("flash"):
		overlay.flash()
	await JumpscareCamera.run(self, get_viewport().get_camera_3d())
	_jumpscaring = false
	visible = false
	set_process(false)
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


func _animate(delta: float) -> void:
	_phase += delta * sway_speed
	position.y = _base_y + sin(_phase) * sway_height
	var breath := 1.0 + sin(_phase * 0.73) * 0.006
	scale = Vector3(_base_scale.x * breath, _base_scale.y, _base_scale.z)


func _place_at_spawn() -> void:
	if _spawn == null:
		_base_y = position.y
		return
	global_position = _spawn.global_position
	_base_y = position.y


func _stop_tween() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = null
