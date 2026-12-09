extends RefCounted

const MOVE_SECONDS := 0.55
const HOLD_SECONDS := 0.85
const DISTANCE := 0.75
const HEAD_FROM_TOP := 0.11
const ZOOM_FOV := 40.0


static func run(sprite: Sprite3D, player_camera: Camera3D) -> void:
	if sprite == null or player_camera == null or sprite.texture == null:
		return
	var tree := sprite.get_tree()
	if tree == null:
		return
	var camera := tree.get_first_node_in_group("jumpscare_camera") as Camera3D
	if camera == null:
		camera = player_camera
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_freeze_look(player_camera)
	sprite.visible = true
	sprite.modulate.a = 1.0
	var sprite_height := float(sprite.texture.get_height()) * sprite.pixel_size * sprite.scale.y
	var head := sprite.global_position + Vector3.UP * (sprite_height * (0.5 - HEAD_FROM_TOP))
	var start_transform := player_camera.global_transform
	var start_fov := player_camera.fov
	camera.global_transform = start_transform
	camera.fov = start_fov
	camera.current = true
	var approach := start_transform.origin - head
	if approach.length() < 0.001:
		approach = start_transform.basis.z
	var target_position := head + approach.normalized() * DISTANCE
	var target_transform := Transform3D(Basis.looking_at(head - target_position, Vector3.UP), target_position)
	var elapsed := 0.0
	while elapsed < MOVE_SECONDS:
		await tree.process_frame
		elapsed += camera.get_process_delta_time()
		var t := clampf(elapsed / MOVE_SECONDS, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - t, 3.0)
		camera.global_transform = start_transform.interpolate_with(target_transform, eased)
		camera.fov = lerpf(start_fov, ZOOM_FOV, eased)
	elapsed = 0.0
	while elapsed < HOLD_SECONDS:
		await tree.process_frame
		elapsed += camera.get_process_delta_time()
		var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.012
		camera.global_transform = Transform3D(
			target_transform.basis,
			target_position + target_transform.basis.x * jitter.x + target_transform.basis.y * jitter.y
		)
	camera.global_transform = target_transform
	camera.fov = ZOOM_FOV


static func _freeze_look(camera: Camera3D) -> void:
	var node: Node = camera
	while node != null:
		if node.has_method("set_look_enabled"):
			node.call("set_look_enabled", false)
			return
		node = node.get_parent()
