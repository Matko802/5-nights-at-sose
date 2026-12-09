extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var desk_spot_path: NodePath = ^"../ViewSpots/Desk"
@export var window_spot_path: NodePath = ^"../ViewSpots/Window"
@export var hall_spot_path: NodePath = ^"../ViewSpots/Hall"
@export var path_hitboxes_path: NodePath = ^"../SchoolMap/PathHitboxes"
@export var lock_look_at_window: bool = true
@export var lock_look_at_hall: bool = true
@export_range(0.0, 20.0, 0.5) var label_drop_degrees: float = 0.0
@export_range(0.0, 3.0, 0.1) var hide_within_meters: float = 0.6
@export_range(0.0, 120.0, 1.0) var edge_margin: float = 28.0
@export_range(8, 40, 1) var start_font_size: int = 22
@export_range(8, 40, 1) var move_font_size: int = 15
@export_range(0.1, 0.6, 0.01) var walk_clearance: float = 0.32
@export_range(0.05, 0.4, 0.01) var path_step: float = 0.15
@export var room_min: Vector2 = Vector2(-5.8, -4.7)
@export var room_max: Vector2 = Vector2(5.8, 4.7)
@export_range(0.0, 1.0, 0.05) var spot_clear_radius: float = 0.45

@onready var _root: Control = $Root
@onready var _desk_hotspot: Button = $Root/DeskHotspot
@onready var _window_hotspot: Button = $Root/WindowHotspot
@onready var _hall_hotspot: Button = $Root/HallHotspot
@onready var _desk_spot: Node3D = get_node_or_null(desk_spot_path)
@onready var _window_spot: Node3D = get_node_or_null(window_spot_path)
@onready var _hall_spot: Node3D = get_node_or_null(hall_spot_path)

var _player: Node = null
var _camera: Camera3D = null
var _placed: Array[Rect2] = []
var _big_labels: bool = false
var _astar: AStarGrid2D = null
var _obstacles: Array[Rect2] = []
var _columns: int = 0
var _rows: int = 0
var _bottom_reserve: float = 0.0
var _view_origin: Vector3 = Vector3.ZERO
var _view_yaw: float = 0.0
var _view_pitch: float = 0.0


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_bottom_reserve = 150.0 if DisplayServer.is_touchscreen_available() else 0.0
	if _player != null:
		_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
	for hotspot in [_window_hotspot, _hall_hotspot]:
		hotspot.size = hotspot.custom_minimum_size
	_desk_hotspot.text = "Back"
	_desk_hotspot.add_theme_font_size_override("font_size", move_font_size)
	_root.visible = false
	call_deferred("_ensure_nav")


func _process(_delta: float) -> void:
	var enabled := (
		_player != null
		and _camera != null
		and _desk_spot != null
		and _window_spot != null
		and _hall_spot != null
		and bool(_player.get("look_enabled"))
		and not get_tree().paused
	)
	var walking := (
		_player != null
		and _player.has_method("is_walking")
		and bool(_player.is_walking())
	)
	var should_show := enabled and not walking
	if _root.visible != should_show:
		_root.visible = should_show
	if not enabled or walking:
		return
	_update_view()
	var origin := _view_origin
	var at_desk := origin.distance_to(_desk_spot.global_position) <= hide_within_meters
	var at_window := origin.distance_to(_window_spot.global_position) <= hide_within_meters
	var at_hall := origin.distance_to(_hall_spot.global_position) <= hide_within_meters
	_apply_font(at_desk)
	_placed.clear()
	if at_desk:
		_desk_hotspot.visible = false
	else:
		_place_back()
	_place(_window_hotspot, _window_spot, at_hall, false)
	_place(_hall_hotspot, _hall_spot, at_window, false)


func _place_back() -> void:
	if not _desk_hotspot.visible:
		_desk_hotspot.visible = true
	_placed.append(Rect2(_desk_hotspot.position, _desk_hotspot.size))


func _update_view() -> void:
	var view := _camera.get_global_transform_interpolated()
	_view_origin = view.origin
	var forward := -view.basis.z
	_view_yaw = rad_to_deg(atan2(-forward.x, -forward.z))
	_view_pitch = rad_to_deg(atan2(forward.y, Vector2(forward.x, forward.z).length()))


func _apply_font(at_desk: bool) -> void:
	if at_desk == _big_labels:
		return
	_big_labels = at_desk
	var size := start_font_size if at_desk else move_font_size
	_window_hotspot.add_theme_font_size_override("font_size", size)
	_hall_hotspot.add_theme_font_size_override("font_size", size)


func _place(hotspot: Button, spot: Node3D, blocked: bool, pin_to_edge: bool) -> void:
	var screen := _root.size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	var origin := _view_origin
	if blocked or origin.distance_to(spot.global_position) <= hide_within_meters:
		if hotspot.visible:
			hotspot.visible = false
		return
	if not hotspot.visible:
		hotspot.visible = true
	var current := Vector2(_view_yaw, _view_pitch)
	var to_target := spot.global_position - origin
	var yaw_to := rad_to_deg(atan2(-to_target.x, -to_target.z))
	var pitch_to := rad_to_deg(atan2(to_target.y, Vector2(to_target.x, to_target.z).length()))
	var half_vertical := deg_to_rad(_camera.fov) * 0.5
	var half_horizontal := atan(tan(half_vertical) * screen.x / screen.y)
	var yaw_ratio := _screen_ratio(
		deg_to_rad(wrapf(yaw_to - current.x, -180.0, 180.0)), half_horizontal)
	var pitch_ratio := _screen_ratio(
		deg_to_rad(pitch_to - label_drop_degrees - current.y), half_vertical)
	var center := screen * 0.5
	var point := Vector2(
		center.x * (1.0 - yaw_ratio),
		center.y * (1.0 - pitch_ratio)
	)
	var half := hotspot.size * 0.5
	if not pin_to_edge:
		if (
			point.x < edge_margin + half.x
			or point.x > screen.x - edge_margin - half.x
			or point.y < edge_margin + half.y
			or point.y > screen.y - edge_margin - _bottom_reserve - half.y
		):
			hotspot.visible = false
			return
	var rect := Rect2(
		Vector2(
			clampf(point.x - half.x, edge_margin, screen.x - hotspot.size.x - edge_margin),
			clampf(point.y - half.y, edge_margin, screen.y - hotspot.size.y - edge_margin - _bottom_reserve)
		),
		hotspot.size
	)
	rect.position = _resolve(rect)
	hotspot.position = rect.position
	_placed.append(rect)


func _resolve(rect: Rect2) -> Vector2:
	var step := rect.size.y + 8.0
	var limit := _root.size.y - rect.size.y - edge_margin - _bottom_reserve
	for attempt in 8:
		if not _overlaps(rect):
			return rect.position
		rect.position.y += step
		if rect.position.y > limit:
			rect.position.y = edge_margin
	return rect.position


func _overlaps(rect: Rect2) -> bool:
	for placed in _placed:
		if placed.grow(4.0).intersects(rect):
			return true
	return false


func _screen_ratio(angle: float, half_fov: float) -> float:
	if absf(angle) >= half_fov:
		return signf(angle)
	return tan(angle) / tan(half_fov)


func _spot_angles(spot: Node3D) -> Vector2:
	var forward := -spot.global_basis.z
	return Vector2(
		rad_to_deg(atan2(-forward.x, -forward.z)),
		rad_to_deg(atan2(forward.y, Vector2(forward.x, forward.z).length()))
	)


func _on_desk_hotspot_pressed() -> void:
	_walk_to(_desk_spot, false)


func _on_window_hotspot_pressed() -> void:
	_walk_to(_window_spot, lock_look_at_window)


func _on_hall_hotspot_pressed() -> void:
	_walk_to(_hall_spot, lock_look_at_hall)


func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_W:
		_enter_looked_at_spot()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_S and _desk_hotspot.visible:
		_on_desk_hotspot_pressed()
		get_viewport().set_input_as_handled()


func _enter_looked_at_spot() -> void:
	var center := _root.size * 0.5
	var best: Button = null
	var best_distance := INF
	for pair in [[_window_hotspot, _window_spot], [_hall_hotspot, _hall_spot]]:
		var hotspot: Button = pair[0]
		var spot: Node3D = pair[1]
		if not hotspot.visible or spot == null:
			continue
		var distance := (hotspot.position + hotspot.size * 0.5).distance_to(center)
		if distance < best_distance:
			best_distance = distance
			best = hotspot
	if best == _window_hotspot:
		_on_window_hotspot_pressed()
	elif best == _hall_hotspot:
		_on_hall_hotspot_pressed()


func _walk_to(spot: Node3D, lock_after: bool) -> void:
	if _player == null or spot == null or not _player.has_method("walk_path"):
		return
	var angles := _spot_angles(spot)
	var path := _find_path(_player.position, spot.global_position)
	_player.walk_path(path, angles.x, angles.y, lock_after)


func _find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	_ensure_nav()
	var raw := PackedVector3Array([from])
	var start_id := _nearest_id(Vector2(from.x, from.z))
	var end_id := _nearest_id(Vector2(to.x, to.z))
	var cells := PackedVector2Array()
	if start_id.x >= 0 and end_id.x >= 0:
		cells = _astar.get_point_path(start_id, end_id)
	for cell in cells:
		raw.append(Vector3(cell.x, from.y, cell.y))
	if cells.is_empty():
		push_warning("ViewHotspots: no clear route to %s, walking straight" % to)
		if end_id.x >= 0:
			var nearest := _astar.get_point_position(end_id)
			raw.append(Vector3(nearest.x, from.y, nearest.y))
	raw.append(to)
	return _simplify(raw)


func _ensure_nav() -> void:
	if _astar != null:
		return
	_obstacles = _collect_obstacles()
	_columns = int(floor((room_max.x - room_min.x) / path_step)) + 1
	_rows = int(floor((room_max.y - room_min.y) / path_step)) + 1
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _columns, _rows)
	_astar.cell_size = Vector2(path_step, path_step)
	_astar.offset = room_min
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for row in _rows:
		for column in _columns:
			var point := Vector2(
				room_min.x + column * path_step,
				room_min.y + row * path_step
			)
			if not _is_clear(point):
				_astar.set_point_solid(Vector2i(column, row), true)
	_astar.update()


func _nearest_id(point: Vector2) -> Vector2i:
	var center := Vector2i(
		roundi((point.x - room_min.x) / path_step),
		roundi((point.y - room_min.y) / path_step)
	)
	for radius in range(0, maxi(_columns, _rows)):
		for row in range(center.y - radius, center.y + radius + 1):
			for column in range(center.x - radius, center.x + radius + 1):
				if maxi(absi(column - center.x), absi(row - center.y)) != radius:
					continue
				var cell := Vector2i(column, row)
				if _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell):
					return cell
	return Vector2i(-1, -1)


func _is_clear(point: Vector2) -> bool:
	for spot in [_desk_spot, _window_spot, _hall_spot]:
		if spot == null:
			continue
		var spot_point := Vector2(spot.global_position.x, spot.global_position.z)
		if point.distance_to(spot_point) <= spot_clear_radius:
			return true
	for rect in _obstacles:
		if rect.grow(walk_clearance).has_point(point):
			return false
	return true


func _line_clear(from: Vector3, to: Vector3) -> bool:
	var distance := Vector2(from.x, from.z).distance_to(Vector2(to.x, to.z))
	var steps := maxi(2, int(ceil(distance / (path_step * 0.5))))
	for step in range(1, steps):
		var ratio := float(step) / float(steps)
		var point := Vector2(
			lerpf(from.x, to.x, ratio),
			lerpf(from.z, to.z, ratio)
		)
		if not _is_clear(point):
			return false
	return true


func _simplify(raw: PackedVector3Array) -> PackedVector3Array:
	if raw.size() <= 2:
		return raw
	var result := PackedVector3Array([raw[0]])
	var index := 0
	while index < raw.size() - 1:
		var next := raw.size() - 1
		while next > index + 1 and not _line_clear(raw[index], raw[next]):
			next -= 1
		result.append(raw[next])
		index = next
	return result


func _collect_obstacles() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var hitboxes := get_node_or_null(path_hitboxes_path)
	if hitboxes != null and hitboxes.has_method("get_rects"):
		rects = hitboxes.get_rects()
	return rects
