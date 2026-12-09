extends Node

const HALL_LAYER := 1 << 1

@export var shadowless_groups: Array[NodePath] = [
	NodePath("SchoolMap/Exterior"),
	NodePath("SchoolMap/Props/Fixtures"),
	NodePath("SchoolMap/Props/Furniture"),
	NodePath("SchoolMap/Props/Decor"),
]
@export var hall_darkness_groups: Array[NodePath] = [
	NodePath("SchoolMap/Architecture/Hallway"),
	NodePath("SchoolMap/Props/Lockers"),
]
@export var hall_blocking_light_paths: Array[NodePath] = [
	NodePath("SchoolMap/Lights/CeilingLightA"),
	NodePath("SchoolMap/Lights/CeilingLightB"),
	NodePath("SchoolMap/Lights/CeilingLightC"),
	NodePath("SchoolMap/Lights/Moonlight"),
]
@export var batch_groups: Array[NodePath] = [
	NodePath("SchoolMap/Exterior/Forest/Bushes"),
	NodePath("SchoolMap/Exterior/Forest/GroundCover"),
	NodePath("SchoolMap/Exterior/Forest/Shrubs"),
	NodePath("SchoolMap/Exterior/Fence"),
	NodePath("SchoolMap/Props/Desks"),
	NodePath("SchoolMap/Props/Chairs"),
	NodePath("SchoolMap/Props/Lockers"),
]
@export var view_cull_groups: Array[NodePath] = [
	NodePath("SchoolMap/Exterior"),
	NodePath("SchoolMap/Architecture/Hallway"),
]
@export var fixture_batch_groups: Array[NodePath] = [
	NodePath("SchoolMap/Props/Fixtures"),
]
@export_range(2, 64, 1) var min_batch_instances: int = 4
@export_range(45.0, 179.0, 1.0) var view_cull_angle_degrees: float = 100.0
@export_range(0.0, 45.0, 1.0) var view_cull_hysteresis_degrees: float = 12.0
@export_range(0.05, 1.0, 0.01) var view_cull_interval: float = 0.2
@export_range(512, 4096, 256) var texture_min_size: int = 2048

var _batch_index: int = 0
var _view_cull: Array[Dictionary] = []
var _view_cull_clock: float = 0.0


func _ready() -> void:
	set_process(false)
	if QualitySettings.has_signal("changed"):
		QualitySettings.changed.connect(_on_quality_changed)
	call_deferred("_optimize")


func _on_quality_changed() -> void:
	_apply_material_settings()


func _optimize() -> void:
	for path in shadowless_groups:
		var group := get_node_or_null(path)
		if group != null:
			_disable_shadows(group)
	_separate_hall_lighting()
	_collect_view_cull()
	for path in batch_groups:
		var group := get_node_or_null(path)
		if group != null:
			_batch_group(group)
	for path in fixture_batch_groups:
		var fixtures := get_node_or_null(path)
		if fixtures != null:
			_batch_multi_surface(fixtures)
	_apply_material_settings()
	_aim_moonlight()
	set_process(not _view_cull.is_empty())


func _process(delta: float) -> void:
	_view_cull_clock += delta
	if _view_cull_clock < view_cull_interval:
		return
	_view_cull_clock = 0.0
	_update_view_cull()


func _collect_view_cull() -> void:
	_view_cull.clear()
	for path in view_cull_groups:
		var group := get_node_or_null(path)
		if group == null:
			continue
		var box := _node_box(group)
		if box.size.length() > 0.0:
			_view_cull.append({"node": group, "center": box.get_center()})


func _update_view_cull() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var forward := -camera.global_transform.basis.z
	for entry in _view_cull:
		var node := entry["node"] as Node3D
		if node == null:
			continue
		var offset: Vector3 = (entry["center"] as Vector3) - camera.global_position
		var on_screen := true
		if offset.length_squared() > 0.0001:
			var angle := deg_to_rad(view_cull_angle_degrees)
			var hysteresis := deg_to_rad(view_cull_hysteresis_degrees)
			if node.visible:
				angle = minf(angle + hysteresis, deg_to_rad(179.0))
			else:
				angle = maxf(angle - hysteresis, 0.0)
			on_screen = forward.dot(offset.normalized()) >= cos(angle)
		if node.visible != on_screen:
			node.visible = on_screen


func _node_box(node: Node) -> AABB:
	var box := AABB()
	var has_box := false
	for entry in node.find_children("*", "GeometryInstance3D", true, false):
		var instance := entry as GeometryInstance3D
		var mesh: Mesh = null
		if instance is MeshInstance3D:
			mesh = (instance as MeshInstance3D).mesh
		elif instance is MultiMeshInstance3D:
			var multi := instance as MultiMeshInstance3D
			mesh = multi.multimesh.mesh if multi.multimesh != null else null
		if mesh == null:
			continue
		var world_box := instance.global_transform * mesh.get_aabb()
		box = world_box if not has_box else box.merge(world_box)
		has_box = true
	return box


func _aim_moonlight() -> void:
	var moon := get_node_or_null("SchoolMap/Lights/Moonlight") as DirectionalLight3D
	if moon == null:
		return
	moon.light_color = Color(0.68, 0.71, 0.76)
	moon.light_energy = 0.28


func _separate_hall_lighting() -> void:
	for path in hall_darkness_groups:
		var group := get_node_or_null(path)
		if group == null:
			continue
		for entry in group.find_children("*", "GeometryInstance3D", true, false):
			var instance := entry as GeometryInstance3D
			if instance != null:
				instance.layers = HALL_LAYER
	for path in hall_blocking_light_paths:
		var light := get_node_or_null(path) as Light3D
		if light != null:
			light.light_cull_mask = light.light_cull_mask & ~HALL_LAYER


func _disable_shadows(group: Node) -> void:
	for entry in group.find_children("*", "GeometryInstance3D", true, false):
		var instance := entry as GeometryInstance3D
		if instance != null:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _batch_group(group: Node) -> void:
	var buckets := {}
	for entry in group.find_children("*", "MeshInstance3D", true, false):
		var instance := entry as MeshInstance3D
		if instance == null or instance.mesh == null:
			continue
		if instance.mesh.get_surface_count() != 1:
			continue
		if not instance.is_visible_in_tree():
			continue
		var material := instance.get_active_material(0)
		var material_id := material.get_instance_id() if material != null else 0
		var key := "%d|%d|%d|%d" % [
			instance.mesh.get_instance_id(),
			material_id,
			instance.cast_shadow,
			instance.layers,
		]
		if not buckets.has(key):
			buckets[key] = {
				"mesh": instance.mesh,
				"material": material,
				"cast_shadow": instance.cast_shadow,
				"layers": instance.layers,
				"instances": [],
			}
		buckets[key]["instances"].append(instance)
	for bucket in buckets.values():
		var instances: Array = bucket["instances"]
		if instances.size() >= min_batch_instances:
			_make_batch(group, bucket)
	_batch_index += 1


func _make_batch(group: Node, bucket: Dictionary) -> void:
	var instances: Array = bucket["instances"]
	var mesh: Mesh = bucket["mesh"]
	var material: Material = bucket["material"]
	var batch := MultiMeshInstance3D.new()
	batch.name = "StaticBatch%d" % _batch_index
	batch.cast_shadow = bucket["cast_shadow"] as GeometryInstance3D.ShadowCastingSetting
	batch.layers = int(bucket["layers"])
	if material != null:
		batch.material_override = material
	group.add_child(batch)
	batch.global_transform = Transform3D.IDENTITY
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = instances.size()
	var merged := AABB()
	var has_bounds := false
	for index in instances.size():
		var instance: MeshInstance3D = instances[index]
		var instance_transform := instance.global_transform
		multimesh.set_instance_transform(index, instance_transform)
		var instance_bounds := instance_transform * mesh.get_aabb()
		merged = instance_bounds if not has_bounds else merged.merge(instance_bounds)
		has_bounds = true
		instance.visible = false
		if instance.get_child_count() == 0:
			instance.queue_free()
	if has_bounds:
		multimesh.custom_aabb = merged
	batch.multimesh = multimesh
	_batch_index += 1


func _batch_multi_surface(group: Node) -> void:
	var buckets := {}
	for entry in group.find_children("*", "MeshInstance3D", true, false):
		var instance := entry as MeshInstance3D
		if instance == null or instance.mesh == null:
			continue
		if not instance.is_visible_in_tree():
			continue
		if instance.material_override != null:
			continue
		if _has_surface_override(instance):
			continue
		var key := "%d|%d|%d" % [
			instance.mesh.get_instance_id(),
			instance.cast_shadow,
			instance.layers,
		]
		if not buckets.has(key):
			buckets[key] = {
				"mesh": instance.mesh,
				"cast_shadow": instance.cast_shadow,
				"layers": instance.layers,
				"instances": [],
			}
		buckets[key]["instances"].append(instance)
	for bucket in buckets.values():
		_make_multi_surface_batch(group, bucket)


func _has_surface_override(instance: MeshInstance3D) -> bool:
	for index in instance.mesh.get_surface_count():
		if instance.get_surface_override_material(index) != null:
			return true
	return false


func _make_multi_surface_batch(group: Node, bucket: Dictionary) -> void:
	var instances: Array = bucket["instances"]
	if instances.is_empty():
		return
	var mesh: Mesh = bucket["mesh"]
	var batch := MultiMeshInstance3D.new()
	batch.name = "StaticBatch%d" % _batch_index
	batch.cast_shadow = bucket["cast_shadow"] as GeometryInstance3D.ShadowCastingSetting
	batch.layers = int(bucket["layers"])
	group.add_child(batch)
	batch.global_transform = Transform3D.IDENTITY
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = instances.size()
	var merged := AABB()
	var has_bounds := false
	for index in instances.size():
		var instance: MeshInstance3D = instances[index]
		var instance_transform := instance.global_transform
		multimesh.set_instance_transform(index, instance_transform)
		var instance_bounds := instance_transform * mesh.get_aabb()
		merged = instance_bounds if not has_bounds else merged.merge(instance_bounds)
		has_bounds = true
		instance.visible = false
		instance.queue_free()
	if has_bounds:
		multimesh.custom_aabb = merged
	batch.multimesh = multimesh
	_batch_index += 1


func _apply_material_settings() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		scene = get_parent()
	if scene == null:
		return
	var texture_scale := float(QualitySettings.values.get("texture_scale", 1.0))
	var normal_maps := bool(QualitySettings.values.get("normal_maps", true))
	var mesh_detail := float(QualitySettings.values.get("mesh_detail", 1.0))
	for entry in scene.find_children("*", "GeometryInstance3D", true, false):
		(entry as GeometryInstance3D).lod_bias = mesh_detail
	var materials := {}
	var textures := {}
	for entry in scene.find_children("*", "GeometryInstance3D", true, false):
		if entry is MeshInstance3D:
			var instance := entry as MeshInstance3D
			if instance.mesh == null:
				continue
			if instance.material_override != null:
				materials[instance.material_override.get_instance_id()] = instance.material_override
			for index in instance.mesh.get_surface_count():
				var override := instance.get_surface_override_material(index)
				if override != null:
					materials[override.get_instance_id()] = override
				var material := instance.mesh.surface_get_material(index)
				if material != null:
					materials[material.get_instance_id()] = material
		elif entry is MultiMeshInstance3D:
			var multi := entry as MultiMeshInstance3D
			if multi.multimesh == null or multi.multimesh.mesh == null:
				continue
			if multi.material_override != null:
				materials[multi.material_override.get_instance_id()] = multi.material_override
			for index in multi.multimesh.mesh.get_surface_count():
				var material := multi.multimesh.mesh.surface_get_material(index)
				if material != null:
					materials[material.get_instance_id()] = material
	for material in materials.values():
		if not (material is BaseMaterial3D):
			continue
		var base := material as BaseMaterial3D
		if not base.has_meta("original_normal_enabled"):
			base.set_meta("original_normal_enabled", base.normal_enabled)
		base.normal_enabled = bool(base.get_meta("original_normal_enabled")) and normal_maps
		for texture in [
			base.albedo_texture,
			base.normal_texture,
			base.roughness_texture,
			base.metallic_texture,
			base.emission_texture,
		]:
			if texture != null and texture.resource_path != "":
				textures[texture.get_instance_id()] = texture
	for texture in textures.values():
		var rid: RID = texture.get_rid()
		var width: int = texture.get_width()
		var height: int = texture.get_height()
		if texture_scale >= 1.0:
			RenderingServer.texture_set_size_override(rid, width, height)
			continue
		if width < texture_min_size or height < texture_min_size:
			continue
		RenderingServer.texture_set_size_override(
			rid,
			maxi(1, int(float(width) * texture_scale)),
			maxi(1, int(float(height) * texture_scale))
		)
