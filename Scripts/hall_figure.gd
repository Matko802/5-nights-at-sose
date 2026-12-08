extends Sprite3D

const JumpscareCamera := preload("res://Scripts/jumpscare_camera.gd")

signal escaped

@export var clock_path: NodePath = ^"../NightClock"
@export var spawn_spot_path: NodePath = ^"../HallSpawn"
@export var door_spot_path: NodePath = ^"../HallDoor"
@export var display_name: String = "The hall figure"
@export_range(0.0, 6.0, 0.01) var start_hour: float = 1.0
@export_range(1.0, 120.0, 0.5) var step_seconds: float = 20.0
@export_range(1, 16, 1) var step_count: int = 6
@export_range(0.1, 5.0, 0.05) var move_seconds: float = 1.1
@export_range(0.0, 1.0, 0.01) var peak_alpha: float = 1.0

@onready var _step_timer: Timer = $StepTimer

var _clock: Node = null
var _spawn: Node3D = null
var _door: Node3D = null
var _base_y: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _step_index: int = 0
var _advancing: bool = false
var _moving: bool = false
var _resolved: bool = false
var _jumpscaring: bool = false
var _move_tween: Tween = null


func _ready() -> void:
	_clock = get_node_or_null(clock_path)
	_spawn = get_node_or_null(spawn_spot_path)
	_door = get_node_or_null(door_spot_path)
	_base_scale = scale
	_step_timer.timeout.connect(_on_step_timer_timeout)
	if _clock != null:
		if _clock.has_signal("night_started"):
			_clock.night_started.connect(_on_night_started)
		if _clock.has_signal("night_finished"):
			_clock.night_finished.connect(_on_night_finished)
	_on_night_started()


func _process(_delta: float) -> void:
	if _jumpscaring or _moving or _resolved or _advancing:
		return
	if _clock == null or not bool(_clock.get("running")):
		return
	if float(_clock.get("time_hours")) < start_hour:
		return
	_begin_advance()


func _on_night_started() -> void:
	_stop_tween()
	_step_timer.stop()
	_resolved = false
	_jumpscaring = false
	_advancing = false
	_moving = false
	_step_index = 0
	_place_at_spawn()
	_hide()
	set_process(true)


func _on_night_finished() -> void:
	_stop_tween()
	_step_timer.stop()
	_resolved = true
	_jumpscaring = false
	_advancing = false
	_moving = false
	_hide()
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


func _begin_jumpscare() -> void:
	if _jumpscaring or _resolved:
		return
	_jumpscaring = true
	_resolved = true
	_advancing = false
	_moving = false
	_step_timer.stop()
	_stop_tween()
	modulate.a = peak_alpha
	visible = true
	var overlay := get_tree().get_first_node_in_group("jumpscare")
	if overlay != null and overlay.has_method("flash"):
		overlay.flash()
	await JumpscareCamera.run(self, get_viewport().get_camera_3d())
	_jumpscaring = false
	_hide()
	set_process(false)
	escaped.emit()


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
	_base_y = position.y


func _stop_tween() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = null
