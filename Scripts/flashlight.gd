extends Node3D

@export_range(0.5, 20.0, 0.1) var draw_speed: float = 2.2
@export_range(0.5, 20.0, 0.1) var holster_speed: float = 1.8
@export var holster_offset := Vector3(0.05, -0.24, 0.06)
@export var holster_rotation := Vector3(-0.85, 0.0, 0.3)
@export_range(0.0, 1.0, 0.01) var kick_from: float = 0.5
@export_range(0.0, 1.0, 0.01) var kick_distance: float = 0.35
@export_range(0.0, 2.0, 0.01) var kick_angle: float = 0.55
@export var idle_sway := Vector3(0.0018, 0.0014, 0.0)
@export var idle_speed: float = 1.4

@onready var _model: Node3D = $Model
@onready var _beam: SpotLight3D = $Beam
@onready var _click: AudioStreamPlayer = $Click

var _on := false
var _draw := 0.0
var _time := 0.0
var _base_position := Vector3.ZERO
var _base_rotation := Vector3.ZERO


func _ready() -> void:
	_base_position = _model.position
	_base_rotation = _model.rotation
	_apply_materials(self)
	_model.position = _base_position + holster_offset
	_model.rotation = _base_rotation + holster_rotation
	visible = false
	_beam.visible = false


func _process(delta: float) -> void:
	_time += delta
	var target := 1.0 if _on else 0.0
	var speed := draw_speed if _on else holster_speed
	_draw = move_toward(_draw, target, delta * speed)
	var raised := smoothstep(0.0, 1.0, _draw)
	var kick := _draw_kick(_draw)
	var sway := Vector3(
		sin(_time * idle_speed) * idle_sway.x,
		sin(_time * idle_speed * 1.7) * idle_sway.y,
		0.0
	) * raised
	var holster_amount := 1.0 - raised - kick * kick_distance
	_model.position = _base_position + holster_offset * holster_amount + sway
	_model.rotation = _base_rotation + holster_rotation * (1.0 - raised)
	_model.rotation.x -= holster_rotation.x * kick * kick_angle
	_model.rotation.z -= holster_rotation.z * kick * kick_angle
	_model.rotation.z += sin(_time * idle_speed * 0.8) * 0.006 * raised
	visible = _draw > 0.001
	_beam.visible = _on and _draw > 0.3


func _draw_kick(progress: float) -> float:
	if not _on or progress <= kick_from:
		return 0.0
	var span := 1.0 - kick_from
	var ratio := clampf((progress - kick_from) / span, 0.0, 1.0)
	return pow(sin(ratio * PI), 2.0)


func set_on(value: bool) -> void:
	if value == _on:
		return
	_set_on(value)
	if _click != null:
		_click.play()


func is_on() -> bool:
	return _on


func get_beam() -> SpotLight3D:
	return _beam


func _set_on(value: bool) -> void:
	_on = value
	if not _on:
		_beam.visible = false
	elif _draw > 0.3:
		_beam.visible = true


func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_materials(child)
