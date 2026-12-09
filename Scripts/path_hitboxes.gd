@tool
extends Node3D

const MAP_SCENE := "res://Assets/map.tscn"
const PREVIEW_NAME := "MapPreview"

var _map_preview: Node = null
var _cached_rects: Array[Rect2] = []
var _cache_ready: bool = false


func _ready() -> void:
	if not Engine.is_editor_hint():
		set_process(false)
		_set_boxes_visible(false)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	if get_tree().edited_scene_root != self:
		return
	if _map_preview != null and is_instance_valid(_map_preview) and _map_preview.is_inside_tree():
		return
	_show_preview()


func get_rects() -> Array[Rect2]:
	if _cache_ready:
		return _cached_rects.duplicate()
	_cached_rects = _scan_rects()
	_cache_ready = not Engine.is_editor_hint()
	return _cached_rects.duplicate()


func _scan_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for entry in find_children("*", "Node3D", true, false):
		var node := entry as Node3D
		if _map_preview != null and is_instance_valid(_map_preview) and _map_preview.is_ancestor_of(node):
			continue
		var box_size := _box_size(node)
		if box_size.x < 0.01 or box_size.z < 0.01:
			continue
		var bounds := AABB(-box_size * 0.5, box_size)
		var minimum := Vector3(INF, INF, INF)
		var maximum := Vector3(-INF, -INF, -INF)
		for index in 8:
			var point := node.global_transform * bounds.get_endpoint(index)
			minimum = minimum.min(point)
			maximum = maximum.max(point)
		var world_size := maximum - minimum
		if world_size.x < 0.01 or world_size.z < 0.01:
			continue
		rects.append(Rect2(Vector2(minimum.x, minimum.z), Vector2(world_size.x, world_size.z)))
	return rects


func _box_size(node: Node3D) -> Vector3:
	if node is CSGBox3D:
		return (node as CSGBox3D).size
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh is BoxMesh:
			return (mesh as BoxMesh).size
	if node is CollisionShape3D:
		var shape := (node as CollisionShape3D).shape
		if shape is BoxShape3D:
			return (shape as BoxShape3D).size
	return Vector3.ZERO


func _show_preview() -> void:
	if _map_preview != null and is_instance_valid(_map_preview) and _map_preview.is_inside_tree():
		return
	for child in get_children(true):
		if child.name == PREVIEW_NAME:
			child.free()
			_map_preview = null
	var scene := load(MAP_SCENE) as PackedScene
	if scene == null:
		return
	var preview := scene.instantiate()
	if preview == null:
		return
	preview.name = PREVIEW_NAME
	preview.process_mode = Node.PROCESS_MODE_DISABLED
	var nested: Array[Node] = []
	for node in preview.find_children("*", "Node3D", true, false):
		if node.get_script() == get_script():
			nested.append(node)
	for node in nested:
		if is_instance_valid(node) and node.get_parent() == preview:
			preview.remove_child(node)
			node.free()
	add_child(preview, false, Node.INTERNAL_MODE_BACK)
	_map_preview = preview


func _set_boxes_visible(value: bool) -> void:
	for entry in find_children("*", "GeometryInstance3D", true, false):
		(entry as GeometryInstance3D).visible = value
