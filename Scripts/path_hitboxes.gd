extends Node3D


func get_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for entry in find_children("*", "CSGBox3D", true, false):
		var box := entry as CSGBox3D
		if box == null:
			continue
		var bounds := AABB(-box.size * 0.5, box.size)
		var minimum := Vector3(INF, INF, INF)
		var maximum := Vector3(-INF, -INF, -INF)
		for index in 8:
			var point := box.global_transform * bounds.get_endpoint(index)
			minimum = minimum.min(point)
			maximum = maximum.max(point)
		var size := maximum - minimum
		if size.x < 0.01 or size.z < 0.01:
			continue
		rects.append(Rect2(Vector2(minimum.x, minimum.z), Vector2(size.x, size.z)))
	return rects
