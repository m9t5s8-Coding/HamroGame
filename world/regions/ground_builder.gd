class_name GroundBuilder
## Turns a height function into a drawn mesh and a matching solid shape.


## height: (x, z) -> float. paint: (x, z) -> Color with weights for the terrain shader.
## Returns [ArrayMesh, HeightMapShape3D].
static func build(extent: float, cell: float, height: Callable, paint: Callable, material: Material) -> Array:
	var side := int(extent * 2.0 / cell) + 1
	var heights := PackedFloat32Array()
	heights.resize(side * side)
	for row in side:
		for column in side:
			heights[row * side + column] = height.call(column * cell - extent, row * cell - extent)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var weights := PackedColorArray()
	var indices := PackedInt32Array()
	points.resize(side * side)
	normals.resize(side * side)
	weights.resize(side * side)
	for row in side:
		for column in side:
			var i := row * side + column
			var x := column * cell - extent
			var z := row * cell - extent
			points[i] = Vector3(x, heights[i], z)
			var west := heights[i - 1] if column > 0 else heights[i]
			var east := heights[i + 1] if column < side - 1 else heights[i]
			var north := heights[i - side] if row > 0 else heights[i]
			var south := heights[i + side] if row < side - 1 else heights[i]
			normals[i] = Vector3(west - east, cell * 2.0, north - south).normalized()
			weights[i] = paint.call(x, z)
			if row < side - 1 and column < side - 1:
				indices.append_array([i, i + 1, i + side, i + 1, i + side + 1, i + side])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	for i in heights.size():
		heights[i] /= cell
	var shape := HeightMapShape3D.new()
	shape.map_width = side
	shape.map_depth = side
	shape.map_data = heights
	return [mesh, shape]


## Adds the ground and unseen walls at its edge. Returns the solid body.
static func place(parent: Node3D, mesh: Mesh, shape: Shape3D, cell: float, edge: float) -> StaticBody3D:
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ground)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	# The height map uses one-metre cells, so it is stored at half size and doubled.
	collider.scale = Vector3.ONE * cell
	body.add_child(collider)
	for i in 36:
		var angle := TAU * i / 36.0
		var wall := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(32, 120, 2)
		wall.shape = box
		wall.position = Vector3(sin(angle), 0.0, cos(angle)) * edge + Vector3.UP * 30.0
		wall.rotation.y = angle
		body.add_child(wall)
	parent.add_child(body)
	return body
