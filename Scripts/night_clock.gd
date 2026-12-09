extends Node

signal hour_changed(hour: int)
signal night_finished
signal night_started

const START_HOUR := 0.0
const END_HOUR := 6.0
const SKY_DEGREES_PER_HOUR := 15.0

const MOON_START_AZIMUTH := 274.0
const MOON_START_ALTITUDE := 38.0
const MOON_END_AZIMUTH := 267.0
const MOON_END_ALTITUDE := 30.0

const DAWN_START_HOUR := 4.5
const DAWN_MAX_STRENGTH := 0.08
const HORIZON_GLOW := 0.0
const HORIZON_GLOW_DAWN := 0.02

@export var seconds_per_game_minute: float = 2.0
@export var apply_interval: float = 0.1
@export_range(0.0, 30.0, 0.5) var sky_update_interval: float = 0.0
@export var world_environment_path: NodePath = ^"../WorldEnvironment"
@export var moonlight_path: NodePath = ^"../SchoolMap/Lights/Moonlight"
@export var digital_clock_path: NodePath = ^"../SchoolMap/Props/Decor/DigitalClock"

var time_hours: float = START_HOUR
var running: bool = false

var _environment: Environment = null
var _sky_material: ShaderMaterial = null
var _moonlight: DirectionalLight3D = null
var _clock_screen_material: ShaderMaterial = null
var _last_hour: int = -1
var _apply_accum: float = 0.0
var _sky_accum: float = 0.0
var _hours_per_second: float = 0.0

var _base_ambient_energy: float = 0.09
var _base_fog_color: Color = Color(0.014, 0.022, 0.04)
var _base_fog_energy: float = 0.25
var _dawn_fog_color: Color = Color(0.02, 0.02, 0.022)


func _ready() -> void:
	_update_rate()
	_resolve_nodes()
	if _environment != null:
		_base_ambient_energy = _environment.ambient_light_energy
		_base_fog_color = _environment.fog_light_color
		_base_fog_energy = _environment.fog_light_energy
	_apply(true)
	set_process(false)


func _process(delta: float) -> void:
	if not running:
		return
	time_hours = minf(time_hours + delta * _hours_per_second, END_HOUR)
	_apply_accum += delta
	_sky_accum += delta
	if _apply_accum >= apply_interval:
		_apply_accum = 0.0
		_apply()
	if time_hours >= END_HOUR - 0.0001:
		running = false
		set_process(false)
		_apply(true)
		night_finished.emit()


func _update_rate() -> void:
	_hours_per_second = 1.0 / maxf(60.0 * seconds_per_game_minute, 0.001)


func start_night() -> void:
	_update_rate()
	time_hours = START_HOUR
	_last_hour = -1
	_apply_accum = 0.0
	_sky_accum = 0.0
	running = true
	set_process(true)
	_apply(true)
	night_started.emit()


func reset_night() -> void:
	running = false
	set_process(false)
	time_hours = START_HOUR
	_last_hour = -1
	_apply_accum = 0.0
	_sky_accum = 0.0
	_apply(true)
	night_started.emit()


func set_time(hours: float) -> void:
	time_hours = clampf(hours, START_HOUR, END_HOUR)
	_apply_accum = 0.0
	_apply(true)


func _resolve_nodes() -> void:
	var world_environment := get_node_or_null(world_environment_path) as WorldEnvironment
	if world_environment != null and world_environment.environment != null:
		_environment = world_environment.environment
		var sky := _environment.sky
		if sky != null:
			_sky_material = sky.sky_material as ShaderMaterial
	_moonlight = get_node_or_null(moonlight_path) as DirectionalLight3D
	if _moonlight != null:
		_moonlight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var digital_clock := get_node_or_null(digital_clock_path)
	if digital_clock != null:
		var screen := digital_clock.get_node_or_null("Screen") as MeshInstance3D
		if screen != null:
			_clock_screen_material = screen.material_override as ShaderMaterial


func _apply(force_sky: bool = false) -> void:
	var t := clampf(time_hours, START_HOUR, END_HOUR)
	var dawn := smoothstep(DAWN_START_HOUR, END_HOUR, t)
	var moon_direction := _moon_direction(t)
	var elapsed := t - START_HOUR

	var apply_sky := force_sky or sky_update_interval <= 0.0 or _sky_accum >= sky_update_interval
	if apply_sky:
		_sky_accum = 0.0
		if _sky_material != null:
			_sky_material.set_shader_parameter("sky_rotation", deg_to_rad(SKY_DEGREES_PER_HOUR * elapsed))
			_sky_material.set_shader_parameter("moon_direction", moon_direction)
			_sky_material.set_shader_parameter("dawn_strength", dawn * DAWN_MAX_STRENGTH)
			_sky_material.set_shader_parameter("horizon_glow", lerpf(HORIZON_GLOW, HORIZON_GLOW_DAWN, dawn))

	if _environment != null:
		_environment.ambient_light_energy = lerpf(_base_ambient_energy, _base_ambient_energy * 1.35, dawn)
		_environment.fog_light_color = _base_fog_color.lerp(_dawn_fog_color, dawn)
		_environment.fog_light_energy = lerpf(_base_fog_energy, _base_fog_energy * 1.3, dawn)

	if _moonlight != null:
		var light_direction := -moon_direction
		var basis := Basis.looking_at(light_direction, Vector3.UP)
		_moonlight.global_transform = Transform3D(basis, _moonlight.global_position)

	if _clock_screen_material != null:
		_clock_screen_material.set_shader_parameter("time_minutes", t * 60.0)

	var whole_hour := int(floor(t))
	if whole_hour != _last_hour:
		_last_hour = whole_hour
		hour_changed.emit(whole_hour)


func _moon_direction(t: float) -> Vector3:
	var progress := (t - START_HOUR) / (END_HOUR - START_HOUR)
	var azimuth := deg_to_rad(lerpf(MOON_START_AZIMUTH, MOON_END_AZIMUTH, progress))
	var altitude := deg_to_rad(lerpf(MOON_START_ALTITUDE, MOON_END_ALTITUDE, progress))
	var horizontal := cos(altitude)
	return Vector3(sin(azimuth) * horizontal, sin(altitude), -cos(azimuth) * horizontal).normalized()
