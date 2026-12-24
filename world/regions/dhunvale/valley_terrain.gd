class_name ValleyTerrain
extends Node3D
## Builds the valley's ground, river, canal water, trees and grass.

const CELL := 2.0

## Kept so that travelling back and forth does not rebuild the ground.
static var _mesh: ArrayMesh
static var _shape: HeightMapShape3D

var _canal_water: Node3D


func _ready() -> void:
	if _mesh == null:
		_build_ground()
	var ground := MeshInstance3D.new()
	ground.mesh = _mesh
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = _shape
	# The height map uses one-metre cells, so it is stored at half size and doubled.
	collider.scale = Vector3.ONE * CELL
	body.add_child(collider)
	add_child(body)
	_build_edge(body)
	_build_river()
	_build_canal_water()
	_plant()


func set_canal_running(running: bool) -> void:
	if running == (_canal_water.get_parent() != null):
		return
	if running:
		add_child(_canal_water)
	else:
		remove_child(_canal_water)


func _exit_tree() -> void:
	if _canal_water and _canal_water.get_parent() == null:
		_canal_water.queue_free()


func _build_ground() -> void:
	var side := int(ValleyShape.EXTENT * 2.0 / CELL) + 1
	var heights := PackedFloat32Array()
	heights.resize(side * side)
	for row in side:
		for column in side:
			heights[row * side + column] = ValleyShape.height(column * CELL - ValleyShape.EXTENT, row * CELL - ValleyShape.EXTENT)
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
			var x := column * CELL - ValleyShape.EXTENT
			var z := row * CELL - ValleyShape.EXTENT
			points[i] = Vector3(x, heights[i], z)
			var west := heights[i - 1] if column > 0 else heights[i]
			var east := heights[i + 1] if column < side - 1 else heights[i]
			var north := heights[i - side] if row > 0 else heights[i]
			var south := heights[i + side] if row < side - 1 else heights[i]
			normals[i] = Vector3(west - east, CELL * 2.0, north - south).normalized()
			var path := 1.0 - smoothstep(0.8, 3.0, ValleyShape.path_distance(x, z))
			var plaza := 1.0 - smoothstep(11.0, 14.0, Vector2(x, z).length())
			var canal := 1.0 - smoothstep(3.0, 6.0, ValleyShape.canal_at(x, z).x)
			weights[i] = Color(maxf(path, plaza), 1.0 if ValleyShape.in_field(x, z) else 0.0, canal)
			if row < side - 1 and column < side - 1:
				indices.append_array([i, i + 1, i + side, i + 1, i + side + 1, i + side])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/terrain.gdshader")
	_mesh.surface_set_material(0, material)
	for i in heights.size():
		heights[i] /= CELL
	_shape = HeightMapShape3D.new()
	_shape.map_width = side
	_shape.map_depth = side
	_shape.map_data = heights


## Unseen walls where the mountains become too steep.
func _build_edge(body: StaticBody3D) -> void:
	for i in 36:
		var angle := TAU * i / 36.0
		var wall := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(32, 120, 2)
		wall.shape = box
		wall.position = Vector3(sin(angle), 0.0, cos(angle)) * ValleyShape.EDGE + Vector3.UP * 30.0
		wall.rotation.y = angle
		body.add_child(wall)


static func _water_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material.set_shader_parameter("round_edge", false)
	material.set_shader_parameter("colour", Color("3b9fc4"))
	material.set_shader_parameter("line_colour", Color("c4f0f0"))
	return material


static func _pool(parent: Node3D, surface: Vector3, radius: float, depth: float, visible_sheet := false) -> void:
	var pool := WaterPool.new()
	pool.radius = radius
	pool.depth = depth
	pool.show_sheet = visible_sheet
	pool.position = surface - Vector3.UP * depth
	parent.add_child(pool)


func _build_river() -> void:
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(340, 46)
	sheet.mesh = plane
	sheet.material_override = _water_material()
	sheet.position = Vector3(0, ValleyShape.RIVER_LEVEL, 139)
	add_child(sheet)
	for i in 13:
		_pool(self, Vector3(-96 + i * 16, ValleyShape.RIVER_LEVEL, 139), 19.0, 0.9)
	for flat: Vector3 in [ValleyShape.FLATS[4], ValleyShape.FLATS[5]]:
		_pool(self, ValleyShape.ground(flat.x, flat.y) + Vector3.UP * 0.22, flat.z - 3.0, 0.22, true)


func _build_canal_water() -> void:
	_canal_water = Node3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last := ValleyShape.CANAL.size() - 1
	for i in last + 1:
		var here := ValleyShape.CANAL[i]
		var before := ValleyShape.CANAL[maxi(i - 1, 0)]
		var after := ValleyShape.CANAL[mini(i + 1, last)]
		var along := Vector2(after.x - before.x, after.y - before.y).normalized()
		var side := Vector3(-along.y, 0.0, along.x) * 4.6
		var level := Vector3(here.x, here.z + ValleyShape.CANAL_WATER, here.y)
		for edge: float in [-1.0, 1.0]:
			tool.set_uv(Vector2(0.5, 0.5))
			tool.add_vertex(level + side * edge)
		if i < last:
			var next := ValleyShape.CANAL[i + 1]
			for k in 8:
				var t := k / 8.0
				_pool(_canal_water, Vector3(lerpf(here.x, next.x, t), lerpf(here.z, next.z, t) + ValleyShape.CANAL_WATER, lerpf(here.y, next.y, t)), 3.8, 0.9)
	var sheet := MeshInstance3D.new()
	sheet.mesh = tool.commit()
	sheet.material_override = _water_material()
	_canal_water.add_child(sheet)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = Sfx.loop_stream(0.12)
	sound.unit_size = 5.0
	sound.max_distance = 45.0
	sound.volume_db = -6.0
	sound.autoplay = true
	sound.position = Vector3(-13, ValleyShape.VILLAGE_HEIGHT, 13)
	_canal_water.add_child(sound)


# --- Plants -----------------------------------------------------------------

func _is_free(x: float, z: float, room: float) -> bool:
	if Vector2(x, z).length() < 40.0 or ValleyShape.path_distance(x, z) < room or ValleyShape.canal_at(x, z).x < 7.0 + room:
		return false
	for flat in ValleyShape.FLATS:
		if Vector2(x - flat.x, z - flat.y).length() < flat.z + room:
			return false
	return z < 112.0 and z > -137.0 and Vector2(x, z).length() < 156.0 and not ValleyShape.in_field(x, z)


func _plant() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var tops: Array[Transform3D] = []
	var blossom: Array[Transform3D] = []
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.35
	trunk_shape.height = 4.0
	var spots: Array[Vector2] = []
	# Orchard rows on the western terraces, then loose trees everywhere.
	for row in 6:
		for column in 9:
			spots.append(Vector2(-112 + row * 9, -28 + column * 9))
	for i in 420:
		spots.append(Vector2(random.randf_range(-165, 165), random.randf_range(-160, 110)))
	for i in spots.size():
		var spot := spots[i]
		if not _is_free(spot.x, spot.y, 3.5):
			continue
		var size := random.randf_range(0.8, 1.35)
		var at := ValleyShape.ground(spot.x, spot.y)
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size)
		trunks.append(Transform3D(turn, at + Vector3.UP * 1.3 * size))
		var crown := blossom if i < 54 else crowns
		crown.append(Transform3D(turn.scaled(Vector3(1.0, 0.8, 1.0)), at + Vector3.UP * 3.4 * size))
		tops.append(Transform3D(turn.scaled(Vector3(0.62, 0.55, 0.62)), at + Vector3(0.7, 4.7, 0.3) * size))
		var collider := CollisionShape3D.new()
		collider.shape = trunk_shape
		collider.position = at + Vector3.UP * 1.6
		body.add_child(collider)
	Props.scatter(self, Toon.cone(0.3, 0.18, 3.0), Toon.material(Color("7a5238"), 0.0, 0.0), trunks)
	var ball := Toon.sphere(1.9)
	ball.radial_segments = 14
	ball.rings = 7
	Props.scatter(self, ball, Toon.material(Color("5f9a45"), 0.0, 0.25), crowns)
	Props.scatter(self, ball, Toon.material(Color("f2a65a"), 0.0, 0.25), blossom)
	Props.scatter(self, ball, Toon.material(Color("86b84f"), 0.0, 0.25), tops)

	var rocks: Array[Transform3D] = []
	for i in 150:
		var x := random.randf_range(-165, 165)
		var z := random.randf_range(-160, 112)
		if _is_free(x, z, 1.5):
			var bulk := random.randf_range(0.3, 1.1)
			rocks.append(Transform3D(Basis.from_euler(Vector3(random.randf(), random.randf() * TAU, random.randf())).scaled(Vector3(bulk * 1.3, bulk * 0.8, bulk)), ValleyShape.ground(x, z)))
	var stone := Toon.sphere(1.0)
	stone.radial_segments = 7
	stone.rings = 4
	Props.scatter(self, stone, Toon.material(Color("9a988c"), 0.0, 0.0), rocks, 130.0)
	_plant_grass(random)


func _plant_grass(random: RandomNumberGenerator) -> void:
	var tuft := _blades(0.42, 0.07, 5)
	var barley := _blades(1.0, 0.06, 4)
	var reeds := _blades(2.0, 0.09, 5)
	var green := _grass_material(Color("75a647"), Color("b8d661"), 0.12)
	var gold := _grass_material(Color("c99a3a"), Color("f5d678"), 0.14)
	var marsh := _grass_material(Color("6f8f45"), Color("c7b36a"), 0.08)
	# Small tiles, so distant ones are skipped.
	var chunks: Dictionary[Vector2i, Array] = {}
	for i in 15000:
		var x := random.randf_range(-150, 150)
		var z := random.randf_range(-138, 110)
		if Vector2(x, z).length() < 15.0 or ValleyShape.path_distance(x, z) < 2.2 or ValleyShape.canal_at(x, z).x < 6.0 or ValleyShape.in_field(x, z):
			continue
		_drop(chunks, x, z, random)
	_scatter_chunks(chunks, tuft, green, 75.0)
	chunks.clear()
	for field in ValleyShape.FIELDS:
		for i in int(field.z * field.w * 9.0):
			var x := field.x + random.randf_range(-field.z, field.z)
			var z := field.y + random.randf_range(-field.w, field.w)
			if ValleyShape.path_distance(x, z) > 2.4:
				_drop(chunks, x, z, random)
	_scatter_chunks(chunks, barley, gold, 95.0)
	chunks.clear()
	for flat: Vector3 in [ValleyShape.FLATS[4], ValleyShape.FLATS[5]]:
		for i in 260:
			var angle := random.randf() * TAU
			var away := flat.z + random.randf_range(-3.5, 3.5)
			_drop(chunks, flat.x + cos(angle) * away, flat.y + sin(angle) * away, random)
	_scatter_chunks(chunks, reeds, marsh, 110.0)


func _drop(chunks: Dictionary[Vector2i, Array], x: float, z: float, random: RandomNumberGenerator) -> void:
	var tile := Vector2i(floori(x / 40.0), floori(z / 40.0))
	if not chunks.has(tile):
		chunks[tile] = []
	var middle := Vector3(tile.x * 40.0 + 20.0, 0.0, tile.y * 40.0 + 20.0)
	var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.75, 1.3))
	chunks[tile].append(Transform3D(turn, ValleyShape.ground(x, z) - middle))


func _scatter_chunks(chunks: Dictionary[Vector2i, Array], mesh: Mesh, material: Material, reach: float) -> void:
	for tile in chunks:
		var holder := Node3D.new()
		holder.position = Vector3(tile.x * 40.0 + 20.0, 0.0, tile.y * 40.0 + 20.0)
		add_child(holder)
		var places: Array[Transform3D] = []
		places.assign(chunks[tile])
		Props.scatter(holder, mesh, material, places, reach, false)


static func _grass_material(bottom: Color, top: Color, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/grass.gdshader")
	material.set_shader_parameter("bottom", bottom)
	material.set_shader_parameter("top", top)
	material.set_shader_parameter("sway", sway)
	return material


static func _blades(tall: float, wide: float, count: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var angle := TAU * i / count
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x) * wide
		var root := out * wide * 1.5
		var points: Array[Vector3] = [root - side, root + side, root + out * tall * 0.3 + Vector3.UP * tall * (0.8 + 0.2 * (i % 2))]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0)]
		for k in 3:
			tool.set_normal(Vector3.UP)
			tool.set_uv(uvs[k])
			tool.add_vertex(points[k])
	return tool.commit()
