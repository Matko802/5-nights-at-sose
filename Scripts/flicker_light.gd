extends OmniLight3D

@export var min_energy: float = 0.5
@export var max_energy: float = 1.8
@export var calm_time_min: float = 4.0
@export var calm_time_max: float = 10.0
@export var burst_time_min: float = 0.2
@export var burst_time_max: float = 0.7
@export_range(1.0, 120.0, 1.0) var update_hz: float = 30.0
@export var fixture_path: NodePath

var _time: float = 0.0
var _next_burst: float = 0.0
var _burst_end: float = 0.0
var _flicker_timer: float = 0.0
var _update_accum: float = 0.0
var _hum: AudioStreamPlayer3D
var _crackle: AudioStreamPlayer3D
var _glow_materials: Array[StandardMaterial3D] = []
var _glow_strength: float = 4.0
var _glow_energy: float = -1.0

func _ready() -> void:
	light_energy = max_energy
	_next_burst = randf_range(calm_time_min, calm_time_max)
	_hum = get_node_or_null("Hum") as AudioStreamPlayer3D
	_crackle = get_node_or_null("Crackle") as AudioStreamPlayer3D
	if _hum != null:
		_hum.play()
	_collect_glow_materials()

func _collect_glow_materials() -> void:
	if fixture_path.is_empty():
		return
	var fixture := get_node_or_null(fixture_path)
	if fixture == null:
		return
	for child in fixture.get_children():
		var mesh_instance := child as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as StandardMaterial3D
			if material == null or not material.emission_enabled:
				continue
			var glow := material.duplicate() as StandardMaterial3D
			if _glow_materials.is_empty():
				_glow_strength = glow.emission_energy_multiplier
			mesh_instance.set_surface_override_material(surface, glow)
			_glow_materials.append(glow)

func _process(delta: float) -> void:
	_time += delta
	_update_accum += delta
	if _update_accum < 1.0 / maxf(update_hz, 1.0):
		return
	var step := _update_accum
	_update_accum = 0.0

	if _time >= _next_burst:
		_burst_end = _time + randf_range(burst_time_min, burst_time_max)
		_next_burst = _burst_end + randf_range(calm_time_min, calm_time_max)

	if _time < _burst_end:
		_flicker_timer -= step
		if _flicker_timer <= 0.0:
			_flicker_timer = randf_range(0.04, 0.11)
			if randf() < 0.55:
				light_energy = min_energy
				_play_crackle()
			else:
				light_energy = max_energy
	else:
		light_energy = lerpf(light_energy, max_energy, step * 6.0)

	_update_glow()

func _play_crackle() -> void:
	if _crackle == null or _crackle.playing:
		return
	_crackle.pitch_scale = randf_range(0.85, 1.15)
	_crackle.play()

func _update_glow() -> void:
	if _glow_materials.is_empty():
		return
	var ratio := clampf(light_energy / max_energy, 0.0, 1.0)
	var energy := _glow_strength * lerpf(0.12, 1.0, ratio)
	if is_equal_approx(energy, _glow_energy):
		return
	_glow_energy = energy
	for material in _glow_materials:
		material.emission_energy_multiplier = energy
