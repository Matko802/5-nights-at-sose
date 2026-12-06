extends Node3D

const PAN_UNLOCK_PIXELS := 4.0
const WALK_HEADING_STEP := 0.12
const WALK_HEADING_LOOK := 0.9
const WALK_CORNER_RADIUS := 0.34
const FOOTSTEP_FIRST := 0.22
const FOOTSTEP_STRIDE := 1.15
const TOUCH_LOOK_DEGREES := 0.22
const FOOTSTEP_STONE := [
	preload("res://Assets/Audio/Footsteps/footstep_stone_1.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_2.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_3.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_4.ogg"),
	preload("res://Assets/Audio/Footsteps/footstep_stone_5.ogg"),
]

@export_range(1.0, 360.0, 1.0) var yaw_limit_degrees: float = 115.0
@export_range(1.0, 89.0, 1.0) var pitch_limit_degrees: float = 55.0
@export_range(10.0, 400.0, 5.0) var pan_speed_degrees: float = 120.0
@export_range(0.0, 0.9, 0.01) var pan_deadzone: float = 0.35
@export_range(0.0, 0.95, 0.01) var pitch_deadzone: float = 0.6
@export_range(1.0, 30.0, 0.5) var pan_response: float = 10.0
@export_range(10.0, 360.0, 1.0) var keyboard_turn_speed: float = 95.0
@export_range(0.5, 8.0, 0.1) var walk_speed: float = 3.4
@export var invert_pan_y: bool = false
@export var look_enabled: bool = true

var walk_progress: float = 0.0:
	set(value):
		walk_progress = value
		if _walking:
			_apply_walk_progress(value)

var _yaw: float = 0.0
var _pitch: float = 0.0
var _yaw_limit: float = 0.0
var _pitch_limit: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _pan_locked: bool = true
var _lock_mouse: Vector2 = Vector2.ZERO
var _walking: bool = false
var _view_locked: bool = false
var _pitch_pan_enabled: bool = true
var _walk_points: PackedVector3Array = PackedVector3Array()
var _walk_heading_track: PackedFloat32Array = PackedFloat32Array()
var _walk_total: float = 0.0
var _walk_from_view: Vector2 = Vector2.ZERO
var _walk_target_view: Vector2 = Vector2.ZERO
var _walk_lock_after: bool = false
var _start_position: Vector3 = Vector3.ZERO
var _base_fov: float = 75.0
var _next_footstep: float = 0.0
var _last_footstep: int = -1
var _touch_look: bool = false
var _touch_index: int = -1
var _touch_turn: float = 0.0
var _flashlight_held: bool = false
var _recenter_frames: int = 0

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _walk_anim: AnimationPlayer = $WalkPlayer
@onready var _motion_anim: AnimationPlayer = $MotionPlayer
@onready var _footsteps: AudioStreamPlayer3D = $Footsteps
@onready var _flashlight: Node3D = $Head/Camera3D/Flashlight


func _ready() -> void:
	_start_position = position
	_base_fov = _camera.fov
	_yaw_limit = deg_to_rad(yaw_limit_degrees)
	_pitch_limit = deg_to_rad(pitch_limit_degrees)
	_touch_look = DisplayServer.is_touchscreen_available()
	_apply_rotation()
	if look_enabled:
		set_look_enabled(true)


func _process(delta: float) -> void:
	_update_flashlight()

	if _recenter_frames > 0:
		_recenter_frames -= 1
		_velocity = Vector2.ZERO
		return

	if not look_enabled or _walking or _view_locked:
		return

	if _touch_look:
		_velocity = Vector2.ZERO
		var turn := _touch_turn
		if Input.is_action_pressed("ui_left"):
			turn += 1.0
		if Input.is_action_pressed("ui_right"):
			turn -= 1.0
		if turn != 0.0:
			_yaw += turn * deg_to_rad(pan_speed_degrees) * delta
			_clamp_rotation()
			_apply_rotation()
		return

	if _pan_locked:
		if get_viewport().get_mouse_position().distance_to(_lock_mouse) <= PAN_UNLOCK_PIXELS:
			return
		_pan_locked = false

	var axes := _cursor_axes()
	if not _pitch_pan_enabled:
		axes.y = 0.0
	var target := axes * deg_to_rad(pan_speed_degrees)
	if invert_pan_y:
		target.y = -target.y
	var turn := 0.0
	if Input.is_action_pressed("ui_left"):
		turn += 1.0
	if Input.is_action_pressed("ui_right"):
		turn -= 1.0
	target.x += turn * deg_to_rad(keyboard_turn_speed)

	_velocity = _velocity.lerp(target, 1.0 - exp(-pan_response * delta))
	_yaw += _velocity.x * delta
	_pitch += _velocity.y * delta
	_clamp_rotation()
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if look_enabled and not _walking and not _view_locked:
			if event.pressed and _touch_index == -1:
				_touch_index = event.index
			elif not event.pressed and event.index == _touch_index:
				_touch_index = -1
		return

	if event is InputEventScreenDrag:
		if look_enabled and not _walking and not _view_locked and event.index == _touch_index:
			_yaw -= deg_to_rad(event.relative.x * TOUCH_LOOK_DEGREES)
			_pitch -= deg_to_rad(event.relative.y * TOUCH_LOOK_DEGREES)
			_clamp_rotation()
			_apply_rotation()
			get_viewport().set_input_as_handled()
		return


func set_flashlight_held(value: bool) -> void:
	_flashlight_held = value


func set_touch_turn(direction: float) -> void:
	_touch_turn = direction


func _update_flashlight() -> void:
	if _flashlight == null or not _flashlight.has_method("set_on"):
		return
	var held := _flashlight_held or Input.is_action_pressed("flashlight")
	var active := held and look_enabled and not _walking
	_flashlight.set_on(active)


func set_look_enabled(value: bool) -> void:
	if not value:
		_stop_walk()
		_touch_turn = 0.0
	look_enabled = value
	_velocity = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if value:
		_lock_pan()
		if not _walking:
			_play_breath()
	else:
		_flashlight_held = false
		_camera.position = Vector3.ZERO
		if _flashlight != null and _flashlight.has_method("set_on"):
			_flashlight.set_on(false)


func walk_to(stand_position: Vector3, yaw_degrees: float, pitch_degrees: float, lock_after: bool) -> void:
	walk_path(PackedVector3Array([stand_position]), yaw_degrees, pitch_degrees, lock_after)


func walk_path(points: PackedVector3Array, yaw_degrees: float, pitch_degrees: float, lock_after: bool) -> void:
	_flashlight_held = false
	_touch_turn = 0.0
	if _flashlight != null and _flashlight.has_method("set_on"):
		_flashlight.set_on(false)
	if not look_enabled or points.size() == 0:
		return
	_stop_walk()
	var path := PackedVector3Array([position])
	for point in points:
		if point.distance_to(path[path.size() - 1]) > 0.001:
			path.append(point)
	if path.size() < 2:
		return
	_walk_points = _round_path(path)
	_walk_total = 0.0
	for index in range(1, _walk_points.size()):
		_walk_total += _walk_points[index - 1].distance_to(_walk_points[index])
	_walk_from_view = Vector2(_yaw, _pitch)
	_build_heading_track()
	_walking = true
	_view_locked = false
	_walk_target_view = Vector2(
		clampf(deg_to_rad(yaw_degrees), -_yaw_limit, _yaw_limit),
		clampf(deg_to_rad(pitch_degrees), -_pitch_limit, _pitch_limit)
	)
	_walk_lock_after = lock_after
	_velocity = Vector2.ZERO
	_lock_pan()
	_next_footstep = FOOTSTEP_FIRST
	_last_footstep = -1
	walk_progress = 0.0
	var duration := clampf(_walk_total / maxf(walk_speed, 0.1), 0.3, 3.0)
	_walk_anim.speed_scale = 1.0 / duration
	_walk_anim.play("walk")
	_motion_anim.play("run")


func reset_view() -> void:
	_stop_walk()
	_touch_turn = 0.0
	position = _start_position
	_yaw = 0.0
	_pitch = 0.0
	_view_locked = false
	_velocity = Vector2.ZERO
	_lock_pan()
	_apply_rotation()
	if look_enabled:
		_play_breath()


func get_view_angles() -> Vector2:
	return Vector2(rad_to_deg(_yaw), rad_to_deg(_pitch))


func set_view_angles(yaw_degrees: float, pitch_degrees: float) -> void:
	_yaw = deg_to_rad(yaw_degrees)
	_pitch = deg_to_rad(pitch_degrees)
	_clamp_rotation()
	_apply_rotation()


func is_walking() -> bool:
	return _walking


func is_flashlight_on() -> bool:
	return _flashlight != null and _flashlight.has_method("is_on") and _flashlight.is_on()


func set_pitch_pan_enabled(value: bool) -> void:
	_pitch_pan_enabled = value


func _apply_walk_progress(value: float) -> void:
	var travel := _walk_total * value
	position = _walk_point(travel)
	_update_footsteps(travel)
	var heading := _walk_heading(travel)
	var blend_in := smoothstep(0.0, 0.5, value)
	var blend_out := smoothstep(0.6, 1.0, value)
	var view_yaw := lerpf(_walk_from_view.x, heading, blend_in)
	var target_yaw := view_yaw + wrapf(_walk_target_view.x - view_yaw, -PI, PI)
	view_yaw = lerpf(view_yaw, target_yaw, blend_out)
	var view_pitch := lerpf(_walk_from_view.y, 0.0, blend_in)
	view_pitch = lerpf(view_pitch, _walk_target_view.y, blend_out)
	_yaw = view_yaw
	_pitch = view_pitch
	rotation = Vector3(0.0, _yaw, 0.0)
	_camera.rotation = Vector3(_pitch, 0.0, 0.0)


func _update_footsteps(travel: float) -> void:
	if travel < _next_footstep:
		return
	_play_footstep()
	while _next_footstep <= travel:
		_next_footstep += FOOTSTEP_STRIDE


func _play_footstep() -> void:
	if _footsteps == null:
		return
	var index := randi() % FOOTSTEP_STONE.size()
	if index == _last_footstep:
		index = (index + 1) % FOOTSTEP_STONE.size()
	_last_footstep = index
	_footsteps.stream = FOOTSTEP_STONE[index]
	_footsteps.pitch_scale = randf_range(0.88, 0.97)
	_footsteps.play()


func _stop_footsteps() -> void:
	if _footsteps != null:
		_footsteps.stop()


func _round_path(path: PackedVector3Array) -> PackedVector3Array:
	if path.size() < 3:
		return path
	var result := PackedVector3Array([path[0]])
	for index in range(1, path.size() - 1):
		var previous := path[index - 1]
		var corner := path[index]
		var next := path[index + 1]
		var radius := minf(
			WALK_CORNER_RADIUS,
			minf(corner.distance_to(previous), corner.distance_to(next)) * 0.5
		)
		if radius <= 0.01:
			result.append(corner)
			continue
		var entry := corner + (previous - corner).normalized() * radius
		var exit := corner + (next - corner).normalized() * radius
		var steps := maxi(3, int(ceil(radius * 2.0 / 0.1)))
		for step in steps + 1:
			var ratio := float(step) / float(steps)
			var point := entry.lerp(corner, ratio).lerp(corner.lerp(exit, ratio), ratio)
			if result[result.size() - 1].distance_to(point) > 0.001:
				result.append(point)
	result.append(path[path.size() - 1])
	return result


func _build_heading_track() -> void:
	_walk_heading_track = PackedFloat32Array()
	if _walk_total <= 0.0:
		return
	var count := int(ceil(_walk_total / WALK_HEADING_STEP)) + 1
	var raw := PackedFloat32Array()
	raw.resize(count)
	var previous := 0.0
	for index in count:
		var travel := minf(index * WALK_HEADING_STEP, _walk_total)
		var behind := maxf(travel - WALK_HEADING_LOOK * 0.45, 0.0)
		var ahead := minf(travel + WALK_HEADING_LOOK, _walk_total)
		var direction := _walk_point(ahead) - _walk_point(behind)
		var yaw := previous
		if direction.length() > 0.001:
			yaw = atan2(-direction.x, -direction.z)
		if index > 0:
			yaw = previous + wrapf(yaw - previous, -PI, PI)
		previous = yaw
		raw[index] = yaw
	_walk_heading_track = _smooth_heading(raw, 5)
	var offset := _walk_heading_track[0] - _walk_from_view.x
	if offset > PI:
		for index in _walk_heading_track.size():
			_walk_heading_track[index] -= TAU
	elif offset < -PI:
		for index in _walk_heading_track.size():
			_walk_heading_track[index] += TAU


func _smooth_heading(raw: PackedFloat32Array, radius: int) -> PackedFloat32Array:
	var values := raw
	for pass_index in 2:
		var next := PackedFloat32Array()
		next.resize(values.size())
		for index in values.size():
			var sum := 0.0
			var weight := 0.0
			for offset in range(-radius, radius + 1):
				var sample := clampi(index + offset, 0, values.size() - 1)
				var tap := float(radius + 1 - absi(offset))
				sum += values[sample] * tap
				weight += tap
			next[index] = sum / weight
		values = next
	return values


func _walk_point(travel: float) -> Vector3:
	var walked := 0.0
	for index in range(1, _walk_points.size()):
		var segment := _walk_points[index - 1].distance_to(_walk_points[index])
		if walked + segment >= travel or index == _walk_points.size() - 1:
			var ratio := 0.0
			if segment > 0.0:
				ratio = clampf((travel - walked) / segment, 0.0, 1.0)
			return _walk_points[index - 1].lerp(_walk_points[index], ratio)
		walked += segment
	return _walk_points[_walk_points.size() - 1]


func _walk_heading(travel: float) -> float:
	if _walk_heading_track.is_empty() or WALK_HEADING_STEP <= 0.0:
		return _yaw
	var position_on_track := clampf(
		travel / WALK_HEADING_STEP, 0.0, float(_walk_heading_track.size() - 1))
	var index := int(floor(position_on_track))
	var next := mini(index + 1, _walk_heading_track.size() - 1)
	return lerpf(_walk_heading_track[index], _walk_heading_track[next],
		position_on_track - float(index))


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"walk":
		_finish_walk()


func _finish_walk() -> void:
	_walking = false
	_stop_footsteps()
	position = _walk_points[_walk_points.size() - 1]
	_yaw = _walk_target_view.x
	_pitch = _walk_target_view.y
	_apply_rotation()
	_view_locked = _walk_lock_after
	_velocity = Vector2.ZERO
	_lock_pan()
	_reset_head()
	_play_breath()


func _play_breath() -> void:
	if _motion_anim == null:
		return
	_reset_head()
	_motion_anim.play("breath")


func _stop_walk() -> void:
	_walking = false
	_stop_footsteps()
	if _walk_anim != null:
		_walk_anim.stop()
		_walk_anim.speed_scale = 1.0
	if _motion_anim != null:
		_motion_anim.stop()
	_reset_head()


func _reset_head() -> void:
	_head.position = Vector3.ZERO
	_head.rotation = Vector3.ZERO
	_camera.fov = _base_fov


func _lock_pan() -> void:
	_pan_locked = true
	_lock_mouse = get_viewport().get_mouse_position()


func center_mouse() -> void:
	if _touch_look:
		return
	var size := get_viewport().get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var point := size * 0.5
	Input.warp_mouse(point)
	_pan_locked = true
	_lock_mouse = point
	_velocity = Vector2.ZERO
	_recenter_frames = 3


func _cursor_axes() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ZERO
	var mouse := get_viewport().get_mouse_position()
	var axes := Vector2(
		-_deadzone((mouse.x / size.x) * 2.0 - 1.0, pan_deadzone),
		-_deadzone((mouse.y / size.y) * 2.0 - 1.0, pitch_deadzone)
	)
	if axes.length() > 1.0:
		axes = axes.normalized()
	return axes


func _deadzone(value: float, zone: float) -> float:
	if zone <= 0.0:
		return value
	var magnitude := absf(value)
	if magnitude <= zone:
		return 0.0
	return signf(value) * (magnitude - zone) / (1.0 - zone)


func _clamp_rotation() -> void:
	var clamped_yaw := clampf(_yaw, -_yaw_limit, _yaw_limit)
	if not is_equal_approx(clamped_yaw, _yaw):
		_velocity.x = 0.0
	_yaw = clamped_yaw
	var clamped_pitch := clampf(_pitch, -_pitch_limit, _pitch_limit)
	if not is_equal_approx(clamped_pitch, _pitch):
		_velocity.y = 0.0
	_pitch = clamped_pitch


func _apply_rotation() -> void:
	_clamp_rotation()
	rotation = Vector3(0.0, _yaw, 0.0)
	_camera.rotation = Vector3(_pitch, 0.0, 0.0)
