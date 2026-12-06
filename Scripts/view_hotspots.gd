extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var desk_spot_path: NodePath = ^"../ViewSpots/Desk"
@export var window_spot_path: NodePath = ^"../ViewSpots/Window"
@export var hall_spot_path: NodePath = ^"../ViewSpots/Hall"
@export var obstacles_path: NodePath = ^"../SchoolMap/Props"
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
var _astar: AStar2D = null
var _obstacles: Array[Rect2] = []


func _ready() -> void:
	_player = get_node_or_null(player_path)
	if _player != null:
		_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
	for hotspot in [_desk_hotspot, _window_hotspot, _hall_hotspot]:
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
	_root.visible = enabled and not walking
	if not enabled or walking:
		return
	var origin := _camera.global_position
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
	var screen := _root.size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	var point := Vector2(
		(screen.x - _desk_hotspot.size.x) * 0.5,
		screen.y - _desk_hotspot.size.y - edge_margin
	)
	_desk_hotspot.visible = true
	_desk_hotspot.position = point
	_placed.append(Rect2(point, _desk_hotspot.size))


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
	var origin := _camera.global_position
	if blocked or origin.distance_to(spot.global_position) <= hide_within_meters:
		hotspot.visible = false
		return
	hotspot.visible = true
	var current: Vector2 = _player.get_view_angles()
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
			or point.y > screen.y - edge_margin - half.y
		):
			hotspot.visible = false
			return
	var rect := Rect2(
		Vector2(
			clampf(point.x - half.x, edge_margin, screen.x - hotspot.size.x - edge_margin),
			clampf(point.y - half.y, edge_margin, screen.y - hotspot.size.y - edge_margin)
		),
		hotspot.size
	)
	rect.position = _resolve(rect)
	hotspot.position = rect.position
	_placed.append(rect)


func _resolve(rect: Rect2) -> Vector2:
	var step := rect.size.y + 8.0
	var limit := _root.size.y - rect.size.y - edge_margin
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
	if start_id >= 0 and end_id >= 0:
		cells = _astar.get_point_path(start_id, end_id)
	for cell in cells:
		raw.append(Vector3(cell.x, from.y, cell.y))
	if cells.is_empty():
		push_warning("ViewHotspots: no clear route to %s, walking straight" % to)
		if end_id >= 0:
			var nearest := _astar.get_point_position(end_id)
			raw.append(Vector3(nearest.x, from.y, nearest.y))
	raw.append(to)
	return _simplify(raw)


func _ensure_nav() -> void:
	if _astar != null:
		return
	_obstacles = _collect_obstacles()
	_astar = AStar2D.new()
	var columns := int(floor((room_max.x - room_min.x) / path_step)) + 1
	var rows := int(floor((room_max.y - room_min.y) / path_step)) + 1
	var free := {}
	for row in rows:
		for column in columns:
			var point := Vector2(
				room_min.x + column * path_step,
				room_min.y + row * path_step
			)
			if not _is_clear(point):
				continue
			var id := row * columns + column
			_astar.add_point(id, point)
			free[id] = true
	for row in rows:
		for column in columns:
			var id := row * columns + column
			if not free.has(id):
				continue
			var right := column + 1 < columns and free.has(id + 1)
			var down := row + 1 < rows and free.has(id + columns)
			if right:
				_astar.connect_points(id, id + 1)
			if down:
				_astar.connect_points(id, id + columns)
			if right and down and free.has(id + columns + 1):
				_astar.connect_points(id, id + columns + 1)
			if column > 0 and down and free.has(id + columns - 1) and free.has(id - 1):
				_astar.connect_points(id, id + columns - 1)


func _nearest_id(point: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for id in _astar.get_point_ids():
		var distance := _astar.get_point_position(id).distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best = id
	return best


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
	var props := get_node_or_null(obstacles_path)
	if props == null:
		return rects
	var spots := PackedVector2Array()
	for spot in [_desk_spot, _window_spot, _hall_spot]:
		if spot != null:
			spots.append(Vector2(spot.global_position.x, spot.global_position.z))
	for group_name in ["Desks", "Chairs", "Furniture"]:
		var group := props.get_node_or_null(group_name)
		if group == null:
			continue
		for child in group.get_children():
			var box := _node_aabb(child)
			if box.size.x <= 0.0 or box.size.z <= 0.0:
				continue
			var rect := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			if group_name == "Chairs" and _touches_spot(rect, spots):
				continue
			rects.append(rect)
	return rects


func _touches_spot(rect: Rect2, spots: PackedVector2Array) -> bool:
	for point in spots:
		if rect.has_point(point):
			return true
	return false


func _node_aabb(node: Node) -> AABB:
	var box := AABB()
	var has_box := false
	for entry in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := entry as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var world_box := mesh_node.global_transform * mesh_node.mesh.get_aabb()
		box = world_box if not has_box else box.merge(world_box)
		has_box = true
	return box
