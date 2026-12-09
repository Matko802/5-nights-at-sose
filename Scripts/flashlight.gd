extends Node3D

signal battery_changed(percent: int)

@export_range(0.5, 20.0, 0.1) var draw_speed: float = 4.0
@export_range(0.5, 20.0, 0.1) var holster_speed: float = 1.8
@export var holster_offset := Vector3(0.05, -0.24, 0.06)
@export var holster_rotation := Vector3(-0.85, 0.0, 0.3)
@export_range(0.0, 1.0, 0.01) var kick_from: float = 0.5
@export_range(0.0, 1.0, 0.01) var kick_distance: float = 0.35
@export_range(0.0, 2.0, 0.01) var kick_angle: float = 0.55
@export_range(1.0, 20.0, 0.5) var kick_fade_speed: float = 8.0
@export var idle_sway := Vector3(0.0018, 0.0014, 0.0)
@export var idle_speed: float = 1.4
@export_range(0.0, 5.0, 0.01) var battery_drain_per_second: float = 0.5
@export_range(0.0, 1.0, 0.01) var flicker_threshold: float = 0.2
@export_range(0.0, 1.0, 0.01) var flicker_min_interval: float = 0.04
@export_range(0.0, 1.0, 0.01) var flicker_max_interval: float = 0.32
@export_range(0.0, 1.0, 0.01) var flicker_min_energy: float = 0.18
@export_range(-40.0, 6.0, 1.0) var flicker_volume_db: float = -8.0

@onready var _model: Node3D = $Model
@onready var _beam: SpotLight3D = $Beam
@onready var _click: AudioStreamPlayer = $Click
@onready var _buzz: AudioStreamPlayer = $BatteryBuzz

var _on := false
var _requested_on := false
var _dead := false
var _draw := 0.0
var _kick := 0.0
var _time := 0.0
var _base_position := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _base_beam_energy := 0.0
var _battery := 100.0
var _last_battery_percent := 100
var _flicker_left := 0.0
var _flicker_energy := 1.0
var _lens_materials: Array[BaseMaterial3D] = []
var _lens_energy := 0.0
var _lens_amount := -1.0


func _ready() -> void:
	_base_position = _model.position
	_base_rotation = _model.rotation
	_base_beam_energy = _beam.light_energy
	_apply_materials(self)
	for material in _lens_materials:
		_lens_energy = material.emission_energy_multiplier
		break
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_model.position = _base_position + holster_offset
	_model.rotation = _base_rotation + holster_rotation
	_buzz.volume_db = flicker_volume_db
	visible = false
	_beam.visible = false
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_update_battery(delta)
	var target := 1.0 if _requested_on and not _dead else 0.0
	var speed := draw_speed if _requested_on else holster_speed
	_draw = move_toward(_draw, target, delta * speed)
	var raised := smoothstep(0.0, 1.0, _draw)
	var kick_target := _draw_kick(_draw)
	_kick = move_toward(_kick, kick_target, delta * kick_fade_speed)
	var sway := Vector3(
		sin(_time * idle_speed) * idle_sway.x,
		sin(_time * idle_speed * 1.7) * idle_sway.y,
		0.0
	) * raised
	var holster_amount := 1.0 - raised - _kick * kick_distance
	_model.position = _base_position + holster_offset * holster_amount + sway
	_model.rotation = _base_rotation + holster_rotation * (1.0 - raised)
	_model.rotation.x -= holster_rotation.x * _kick * kick_angle
	_model.rotation.z -= holster_rotation.z * _kick * kick_angle
	_model.rotation.z += sin(_time * idle_speed * 0.8) * 0.006 * raised
	visible = _draw > 0.001
	_update_flicker(delta)
	if _draw <= 0.0 and not _on and (not _requested_on or _dead):
		set_process(false)


func _update_battery(delta: float) -> void:
	if not _on:
		return
	_battery = maxf(0.0, _battery - battery_drain_per_second * delta)
	var percent := battery_percent()
	if percent != _last_battery_percent:
		_last_battery_percent = percent
		battery_changed.emit(percent)
	if _battery <= 0.0:
		_die()


func _update_flicker(delta: float) -> void:
	if not _on:
		_flicker_energy = 1.0
		_flicker_left = 0.0
		_set_beam_energy(_base_beam_energy)
		_set_beam_visible(false)
		_set_lens(0.0)
		if _buzz.playing:
			_buzz.stop()
		return
	var ratio := _battery / 100.0
	if ratio > flicker_threshold:
		_flicker_energy = 1.0
		_set_beam_energy(_base_beam_energy)
		_set_beam_visible(true)
		_set_lens(1.0)
		if _buzz.playing:
			_buzz.stop()
		return
	if not _buzz.playing:
		_buzz.play()
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		var severity := clampf(1.0 - ratio / maxf(flicker_threshold, 0.001), 0.0, 1.0)
		_flicker_left = randf_range(
			lerpf(flicker_max_interval, flicker_min_interval, severity),
			lerpf(flicker_max_interval, flicker_min_interval, severity) * 1.8
		)
		if randf() < lerpf(0.28, 0.62, severity):
			_flicker_energy = 0.0
		else:
			_flicker_energy = randf_range(flicker_min_energy, 1.0)
	_set_beam_energy(_base_beam_energy * _flicker_energy)
	_set_beam_visible(_flicker_energy > 0.001)
	_set_lens(_flicker_energy)


func _set_beam_energy(value: float) -> void:
	if not is_equal_approx(_beam.light_energy, value):
		_beam.light_energy = value


func _set_beam_visible(value: bool) -> void:
	if _beam.visible != value:
		_beam.visible = value


func _set_lens(amount: float) -> void:
	if is_equal_approx(amount, _lens_amount):
		return
	_lens_amount = amount
	for material in _lens_materials:
		material.emission_energy_multiplier = _lens_energy * amount


func _die() -> void:
	_dead = true
	_set_on(false)
	_requested_on = false
	if _draw > 0.0:
		set_process(true)
	if _buzz.playing:
		_buzz.stop()


func battery_percent() -> int:
	return int(ceilf(_battery))


func is_dead() -> bool:
	return _dead


func refill_battery() -> void:
	_battery = 100.0
	_dead = false
	_last_battery_percent = 100
	_flicker_energy = 1.0
	_flicker_left = 0.0
	battery_changed.emit(100)


func _draw_kick(progress: float) -> float:
	if not _on or progress <= kick_from:
		return 0.0
	var span := 1.0 - kick_from
	var ratio := clampf((progress - kick_from) / span, 0.0, 1.0)
	return pow(sin(ratio * PI), 2.0)


func set_on(value: bool) -> void:
	if value and not _dead and _battery > 0.0:
		set_process(true)
	elif not value and (_draw > 0.0 or _on):
		set_process(true)
	if value == _requested_on:
		if value and not _on and not _dead and _battery > 0.0:
			_set_on(true)
			_play_click(false)
		return
	_requested_on = value
	if value and (_dead or _battery <= 0.0):
		_play_click(true)
		_set_on(false)
		return
	if value == _on:
		return
	_set_on(value)
	_play_click(false)


func _play_click(dead: bool) -> void:
	if _click == null:
		return
	_click.pitch_scale = 0.82 if dead else 1.0
	_click.volume_db = -7.0 if dead else 0.0
	_click.play()


func is_on() -> bool:
	return _on


func get_beam() -> SpotLight3D:
	return _beam


func _set_on(value: bool) -> void:
	_on = value
	_beam.visible = _on
	if _on:
		visible = true


func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh_instance.mesh != null:
			for index in mesh_instance.mesh.get_surface_count():
				var material := mesh_instance.mesh.surface_get_material(index)
				if material is BaseMaterial3D and "Lens" in material.resource_name:
					_lens_materials.append(material as BaseMaterial3D)
	for child in node.get_children():
		_apply_materials(child)
