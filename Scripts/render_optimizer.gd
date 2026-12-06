extends Node

const HALL_LAYER := 1 << 1

@export var shadowless_groups: Array[NodePath] = [NodePath("SchoolMap/Exterior")]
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
	NodePath("SchoolMap/Exterior/Fence"),
]
@export_range(2, 64, 1) var min_batch_instances: int = 4

var _batch_index: int = 0


func _ready() -> void:
	call_deferred("_optimize")


func _optimize() -> void:
	for path in shadowless_groups:
		var group := get_node_or_null(path)
		if group != null:
			_disable_shadows(group)
	_separate_hall_lighting()
	for path in batch_groups:
		var group := get_node_or_null(path)
		if group != null:
			_batch_group(group)
	_aim_moonlight()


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
		var material := instance.get_active_material(0)
		var material_id := material.get_instance_id() if material != null else 0
		var key := "%d|%d|%d" % [instance.mesh.get_instance_id(), material_id, instance.cast_shadow]
		if not buckets.has(key):
			buckets[key] = {
				"mesh": instance.mesh,
				"material": material,
				"cast_shadow": instance.cast_shadow,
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
	batch.cast_shadow = int(bucket["cast_shadow"])
	if material != null:
		batch.material_override = material
	group.add_child(batch)
	batch.global_transform = Transform3D.IDENTITY
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = instances.size()
	for index in instances.size():
		var instance: MeshInstance3D = instances[index]
		multimesh.set_instance_transform(index, instance.global_transform)
		instance.visible = false
		instance.queue_free()
	batch.multimesh = multimesh
	_batch_index += 1
