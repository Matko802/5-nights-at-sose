extends Sprite3D

const JumpscareCamera := preload("res://Scripts/jumpscare_camera.gd")

signal started
signal defeated
signal escaped

@export var clock_path: NodePath = ^"../NightClock"
@export var spawn_spot_path: NodePath = ^""
@export var location_label: String = "The Room"
@export var appear_sound: AudioStream
@export var flash_sound: AudioStream
@export var approach_footsteps: Array[AudioStream] = []
@export_range(0.0, 30.0, 0.1) var approach_lead_seconds: float = 5.0
@export_range(0.1, 2.0, 0.01) var approach_step_seconds: float = 0.5
@export_range(0.1, 3.0, 0.01) var presence_step_seconds: float = 0.8
@export_range(-40.0, 12.0, 0.5) var approach_volume_db: float = -4.0
@export var auto_start: bool = false
@export var repeat_auto: bool = false
@export_range(0.0, 6.0, 0.01) var repeat_delay_hours_min: float = 0.6
@export_range(0.0, 6.0, 0.01) var repeat_delay_hours_max: float = 1.6
@export_range(0.0, 6.0, 0.01) var appear_hour: float = 1.0
@export_range(0.0, 6.0, 0.01) var spawn_latest_hour: float = 1.46
@export_range(0.01, 1.0, 0.01) var life_hours: float = 0.22
@export_range(0.05, 3.0, 0.05) var fade_seconds: float = 0.55
@export_range(0.0, 1.0, 0.01) var peak_alpha: float = 0.92
@export_range(0.0, 0.2, 0.001) var sway_height: float = 0.014
@export_range(0.1, 4.0, 0.05) var sway_speed: float = 0.8
@export_range(0.0, 0.2, 0.001) var breathe_scale: float = 0.006
@export_range(1.0, 20.0, 0.5) var flash_max_distance: float = 5.0
@export_range(0.0, 15.0, 0.5) var flash_angle_slack: float = 4.0
@export_range(0.01, 2.0, 0.01) var flash_seconds: float = 0.25
@export_range(0.1, 5.0, 0.05) var reveal_seconds: float = 1.0
@export_range(0.5, 10.0, 0.1) var flash_fade_speed: float = 4.0
@export_range(0.5, 30.0, 0.1) var jumpscare_seconds: float = 5.0

const FLASH_SAMPLES := [0.35, 0.75, 1.15, 1.55, 1.95]

@onready var _appear_player: AudioStreamPlayer3D = get_node_or_null("AppearSound")
@onready var _approach_player: AudioStreamPlayer3D = get_node_or_null("ApproachSound")
@onready var _flash_player: AudioStreamPlayer3D = get_node_or_null("FlashSound")

var _clock: Node = null
var _spot: Node3D = null
var _base_y: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _phase: float = 0.0
var _spawn_hour: float = 1.0
var _deadline_hour: float = 0.0
var _flash_exposure: float = 0.0
var _flash_fade: float = 1.0
var _started: bool = false
var _defeated: bool = false
var _resolved: bool = false
var _revealed: bool = false
var _reveal_timer: float = 0.0
var _jumpscaring: bool = false
var _jumpscare_timer: float = 0.0
var _flashlight: Node = null
var _approach_started: bool = false
var _approach_timer: float = 0.0
var _approach_step: int = 0
var _presence_timer: float = 0.0
var _flash_sound_played: bool = false


func _ready() -> void:
	_clock = get_node_or_null(clock_path)
	_spot = get_node_or_null(spawn_spot_path) as Node3D
	_base_scale = scale
	_base_y = position.y
	if _appear_player != null:
		_appear_player.stream = appear_sound
		_appear_player.max_distance = 30.0
	if _approach_player != null:
		_approach_player.max_distance = 40.0
		_approach_player.unit_size = 8.0
		_approach_player.volume_db = approach_volume_db
	if _flash_player != null:
		_flash_player.stream = flash_sound
		_flash_player.max_distance = 40.0
	if _clock != null and _clock.has_signal("night_started"):
		_clock.night_started.connect(_on_night_started)
	_on_night_started()


func _process(delta: float) -> void:
	if _clock == null or _jumpscaring:
		return
	var hours := float(_clock.get("time_hours"))
	if not _started:
		_update_approach(delta)
		if auto_start and not _resolved and bool(_clock.get("running")) and hours >= _spawn_hour:
			begin_encounter()
		return
	if _defeated:
		_flash_fade = move_toward(_flash_fade, 0.0, delta * flash_fade_speed)
		_apply_amount(_flash_fade)
		if _flash_fade <= 0.001:
			_started = false
			_defeated = false
			_revealed = false
			_hide()
			_schedule_repeat()
			_update_processing()
		return
	if _revealed:
		_reveal_timer = maxf(0.0, _reveal_timer - delta)
		_apply_amount(1.0)
		_animate(delta, 1.0)
		if _reveal_timer <= 0.0:
			_defeat()
		return
	if hours >= _deadline_hour:
		_begin_jumpscare()
		return
	_jumpscare_timer = maxf(0.0, _jumpscare_timer - delta)
	if _jumpscare_timer <= 0.0:
		_begin_jumpscare()
		return
	_update_flash(delta)
	_update_presence_steps(delta)


func begin_encounter() -> void:
	if _started or _resolved:
		return
	_stop_approach()
	_place_at_spawn()
	_started = true
	_defeated = false
	_resolved = false
	_revealed = false
	_reveal_timer = 0.0
	_flash_exposure = 0.0
	_flash_fade = 1.0
	_phase = 0.0
	_jumpscaring = false
	_jumpscare_timer = jumpscare_seconds
	_presence_timer = maxf(presence_step_seconds, 0.05)
	_stop_flash_sound()
	_hide_visual()
	var hours := float(_clock.get("time_hours")) if _clock != null else 0.0
	_deadline_hour = hours + life_hours
	if _appear_player != null and _appear_player.stream != null:
		_appear_player.play()
	_update_processing()
	started.emit()


func is_active() -> bool:
	return _started and not _defeated and not _resolved


func cancel() -> void:
	_started = false
	_resolved = true
	_defeated = false
	_revealed = false
	_reveal_timer = 0.0
	_stop_approach()
	_stop_presence_steps()
	_stop_flash_sound()
	_hide()
	_update_processing()


func _on_night_started() -> void:
	_started = false
	_defeated = false
	_resolved = false
	_revealed = false
	_reveal_timer = 0.0
	_jumpscaring = false
	_jumpscare_timer = 0.0
	_flash_exposure = 0.0
	_flash_fade = 1.0
	_phase = 0.0
	_stop_approach()
	_stop_presence_steps()
	_stop_flash_sound()
	_place_at_spawn()
	_roll_spawn()
	_hide()
	_update_processing()


func _roll_spawn() -> void:
	var latest := maxf(appear_hour, spawn_latest_hour)
	_spawn_hour = randf_range(appear_hour, latest)


func _schedule_repeat() -> void:
	if not repeat_auto or _clock == null:
		return
	_resolved = false
	var hours := float(_clock.get("time_hours"))
	_spawn_hour = hours + randf_range(repeat_delay_hours_min, repeat_delay_hours_max)


func _update_approach(delta: float) -> void:
	if _approach_player == null or _clock == null or _resolved or not auto_start:
		return
	if _approach_started:
		_approach_timer -= delta
		if _approach_timer <= 0.0:
			_approach_timer += maxf(approach_step_seconds, 0.05)
			_play_approach_step()
		return
	if not bool(_clock.get("running")):
		return
	var hours := float(_clock.get("time_hours"))
	if hours < _spawn_hour - _approach_lead_hours() or hours >= _spawn_hour:
		return
	_approach_started = true
	_approach_timer = maxf(approach_step_seconds, 0.05)
	_play_approach_step()


func _update_presence_steps(delta: float) -> void:
	if _approach_player == null or approach_footsteps.is_empty():
		return
	_presence_timer -= delta
	if _presence_timer > 0.0:
		return
	_presence_timer += maxf(presence_step_seconds, 0.05)
	_play_approach_step()


func _approach_lead_hours() -> float:
	var seconds_per_hour := float(_clock.get("seconds_per_game_minute")) * 60.0
	if seconds_per_hour <= 0.0:
		return 0.0
	return approach_lead_seconds / seconds_per_hour


func _play_approach_step() -> void:
	if _approach_player == null or approach_footsteps.is_empty():
		return
	_approach_player.stream = approach_footsteps[_approach_step % approach_footsteps.size()]
	_approach_step += 1
	_approach_player.pitch_scale = randf_range(0.92, 1.04)
	_approach_player.play()


func _stop_approach() -> void:
	_approach_started = false
	_approach_timer = 0.0
	_approach_step = 0
	if _approach_player != null:
		_approach_player.stop()


func _stop_presence_steps() -> void:
	_presence_timer = 0.0
	if _approach_player != null:
		_approach_player.stop()


func _place_at_spawn() -> void:
	if _spot == null:
		_base_y = position.y
		return
	global_position = _spot.global_position
	_base_y = position.y


func _hide_visual() -> void:
	visible = false
	modulate.a = 0.0


func _hide() -> void:
	if _appear_player != null:
		_appear_player.stop()
	_hide_visual()
	position.y = _base_y
	scale = _base_scale


func _apply_amount(amount: float) -> void:
	modulate.a = clampf(amount, 0.0, 1.0) * peak_alpha
	visible = amount > 0.001


func _animate(delta: float, amount: float) -> void:
	if amount <= 0.001:
		position.y = _base_y
		scale = _base_scale
		return
	_phase += delta * sway_speed
	position.y = _base_y + sin(_phase) * sway_height
	var breath := 1.0 + sin(_phase * 0.73) * breathe_scale
	scale = Vector3(_base_scale.x * breath, _base_scale.y, _base_scale.z)


func _update_flash(delta: float) -> void:
	var flashlight := _get_flashlight()
	if flashlight == null or not flashlight.has_method("is_on") or not flashlight.is_on():
		_flash_sound_played = false
		_flash_exposure = maxf(0.0, _flash_exposure - delta * 2.0)
		return
	if _is_lit(flashlight):
		if not _flash_sound_played:
			_flash_sound_played = true
			if _flash_player != null and _flash_player.stream != null and not _flash_player.playing:
				_flash_player.play()
		_flash_exposure += delta
		if _flash_exposure >= flash_seconds:
			_reveal()
	else:
		_flash_sound_played = false
		_flash_exposure = maxf(0.0, _flash_exposure - delta * 2.0)


func _reveal() -> void:
	if _revealed or _defeated or _resolved:
		return
	_revealed = true
	_reveal_timer = reveal_seconds
	_flash_exposure = 0.0
	_stop_presence_steps()
	_apply_amount(1.0)


func _stop_flash_sound() -> void:
	_flash_sound_played = false
	if _flash_player != null:
		_flash_player.stop()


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


func _defeat() -> void:
	if _defeated:
		return
	_defeated = true
	_resolved = true
	_revealed = false
	_flash_exposure = 0.0
	_flash_fade = clampf(modulate.a / maxf(peak_alpha, 0.001), 0.0, 1.0)
	_stop_presence_steps()
	_stop_flash_sound()
	defeated.emit()


func _begin_jumpscare() -> void:
	if _jumpscaring or _defeated or _resolved:
		return
	_jumpscaring = true
	_resolved = true
	_stop_presence_steps()
	_apply_amount(1.0)
	var overlay := get_tree().get_first_node_in_group("jumpscare")
	if overlay != null and overlay.has_method("flash"):
		overlay.flash()
	await JumpscareCamera.run(self, get_viewport().get_camera_3d())
	_started = false
	_jumpscaring = false
	_revealed = false
	_hide()
	_update_processing()
	escaped.emit()


func _update_processing() -> void:
	set_process(auto_start or repeat_auto or _started or _jumpscaring)
