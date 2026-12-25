class_name MossTerrain
extends Node3D
## Ground, water, giant trees, ferns, fungi and shafts of light.

const CELL := 2.0
const BARK := Color("4a3f52")
const LEAF := Color("2f7f5f")
const LEAF_LIGHT := Color("5fa35a")
const FUNGUS := Color("f08a4b")

static var _mesh: ArrayMesh
static var _shape: HeightMapShape3D

var _shafts: StandardMaterial3D


func _ready() -> void:
	if _mesh == null:
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/terrain.gdshader")
		for pair: Array in [["grass", "4f8a4e"], ["grass_dark", "3a7050"], ["path", "8f7a5c"], ["field", "c8d96f"], ["stone", "6f7f86"], ["rock", "5a5468"]]:
			material.set_shader_parameter(pair[0], Color(str(pair[1])))
		var made := GroundBuilder.build(MossShape.EXTENT, CELL, MossShape.height, _paint, material)
		_mesh = made[0]
		_shape = made[1]
	GroundBuilder.place(self, _mesh, _shape, CELL, MossShape.EDGE)
	_build_water()
	_plant()


static func _paint(x: float, z: float) -> Color:
	var path := 1.0 - smoothstep(0.8, 2.6, MossShape.path_distance(x, z))
	var plaza := 1.0 - smoothstep(9.0, 12.0, Vector2(x, z).distance_to(MossShape.VILLAGE))
	return Color(maxf(path, plaza), 0.0, 0.0)


func _build_water() -> void:
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(320, 44)
	sheet.mesh = plane
	sheet.material_override = ValleyTerrain._water_material()
	sheet.position = Vector3(0, MossShape.RIVER_LEVEL, 131)
	add_child(sheet)
	for i in 11:
		ValleyTerrain._pool(self, Vector3(-80 + i * 16, MossShape.RIVER_LEVEL, 131), 16.0, 0.9)
	# The flooded floor of the sinkhole.
	ValleyTerrain._pool(self, Vector3(MossShape.SINK.x, MossShape.SINK_FLOOR + 0.35, MossShape.SINK.y), 29.0, 0.35, true)


func _is_free(x: float, z: float, room: float) -> bool:
	if Vector2(x, z).distance_to(MossShape.VILLAGE) < 33.0 or Vector2(x, z).distance_to(MossShape.SINK) < 40.0 + room:
		return false
	if MossShape.root_distance(x, z) < 6.5:
		return false
	if MossShape.path_distance(x, z) < room or z > 106.0 or Vector2(x, z).length() > 150.0:
		return false
	for flat in MossShape.FLATS:
		if Vector2(x - flat.x, z - flat.y).length() < flat.z + room:
			return false
	return true


func _plant() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var trunks: Array[Transform3D] = []
	var roots: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var tops: Array[Transform3D] = []
	var shelves: Array[Transform3D] = []
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var spots: Array[Vector2] = []
	for i in 900:
		var x := random.randf_range(-150, 150)
		var z := random.randf_range(-150, 108)
		if not _is_free(x, z, 4.5) or spots.any(func(other: Vector2) -> bool: return other.distance_to(Vector2(x, z)) < 13.0):
			continue
		spots.append(Vector2(x, z))
		var wide := random.randf_range(1.3, 2.6)
		var tall := random.randf_range(24.0, 34.0)
		var at := MossShape.ground(x, z)
		var turn := Basis(Vector3.UP, random.randf() * TAU)
		trunks.append(Transform3D(turn.scaled(Vector3(wide, tall, wide)), at + Vector3.UP * (tall * 0.5 - 1.0)))
		for k in 4:
			var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 4.0 + random.randf())
			roots.append(Transform3D(Basis.looking_at(out + Vector3.DOWN * 0.45).scaled(Vector3(wide * 0.45, wide * 0.45, wide * 2.4)), at + out * wide * 1.3 + Vector3.UP * wide * 0.45))
		crowns.append(Transform3D(turn.scaled(Vector3(wide * 4.6, 3.0, wide * 4.2)), at + Vector3.UP * tall))
		tops.append(Transform3D(turn.scaled(Vector3(wide * 2.9, 2.4, wide * 3.0)), at + Vector3(wide, tall + 3.2, -wide * 0.6)))
		if i % 3 == 0:
			for k in 3:
				var out := Vector3.FORWARD.rotated(Vector3.UP, random.randf() * TAU)
				shelves.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.8, 0.22, 0.8) * random.randf_range(0.7, 1.4)), at + out * wide * 0.95 + Vector3.UP * (1.6 + k * 0.9)))
		var collider := CollisionShape3D.new()
		var form := CylinderShape3D.new()
		form.radius = wide * 0.98
		form.height = tall
		collider.shape = form
		collider.position = at + Vector3.UP * (tall * 0.5 - 1.0)
		body.add_child(collider)
	Props.scatter(self, Toon.cone(1.15, 0.7, 1.0), Toon.material(BARK, 0.0, 0.1), trunks)
	var ball := Toon.sphere(1.0)
	ball.radial_segments = 12
	ball.rings = 6
	Props.scatter(self, ball, Toon.material(BARK, 0.0, 0.1), roots, 90.0)
	# Crowns cast no shadow, or the whole forest floor would go black.
	Props.scatter(self, ball, Toon.material(LEAF, 0.0, 0.2), crowns, 0.0, false)
	Props.scatter(self, ball, Toon.material(LEAF_LIGHT, 0.0, 0.2), tops, 0.0, false)
	Props.scatter(self, ball, Toon.material(FUNGUS, 0.0, 0.4), shelves, 70.0, false)
	_plant_floor(random)
	_light_shafts(random)


func _plant_floor(random: RandomNumberGenerator) -> void:
	var ferns: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	for i in 5200:
		var x := random.randf_range(-145, 145)
		var z := random.randf_range(-145, 108)
		if MossShape.path_distance(x, z) < 2.2 or Vector2(x, z).distance_to(MossShape.VILLAGE) < 13.0 or Vector2(x, z).distance_to(MossShape.SINK) < 31.0:
			continue
		var at := MossShape.ground(x, z)
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.7, 1.5))
		if i % 14 == 0:
			var size := random.randf_range(0.5, 1.3)
			stems.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at + Vector3.UP * 0.2 * size))
			caps.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.6, 1) * size), at + Vector3.UP * 0.46 * size))
		else:
			ferns.append(Transform3D(turn, at))
	var chunks: Dictionary[Vector2i, Array] = {}
	for place in ferns:
		var tile := Vector2i(floori(place.origin.x / 40.0), floori(place.origin.z / 40.0))
		if not chunks.has(tile):
			chunks[tile] = []
		chunks[tile].append(place)
	var blades := ValleyTerrain._blades(0.75, 0.13, 6)
	var green := ValleyTerrain._grass_material(Color("2f6f55"), Color("8fc06a"), 0.05)
	for tile in chunks:
		var holder := Node3D.new()
		holder.position = Vector3(tile.x * 40.0 + 20.0, 0.0, tile.y * 40.0 + 20.0)
		add_child(holder)
		var places: Array[Transform3D] = []
		for place: Transform3D in chunks[tile]:
			places.append(place.translated(-holder.position))
		Props.scatter(holder, blades, green, places, 75.0, false)
	Props.scatter(self, Toon.cone(0.07, 0.05, 0.45), Toon.material(Color("e8dcc4"), 0.0, 0.0), stems, 60.0, false)
	var cap := Toon.sphere(0.24)
	cap.radial_segments = 10
	cap.rings = 5
	Props.scatter(self, cap, Toon.material(FUNGUS, 0.0, 0.4), caps, 60.0, false)


func _light_shafts(random: RandomNumberGenerator) -> void:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(0.85, 0.95, 0.5, 0.07)
	var places: Array[Transform3D] = []
	for i in 46:
		var x := random.randf_range(-130, 130)
		var z := random.randf_range(-130, 100)
		var tilt := Basis.from_euler(Vector3(0.25, random.randf() * 0.4, 0.2)).scaled(Vector3(random.randf_range(0.7, 1.7), 1.0, random.randf_range(0.7, 1.7)))
		places.append(Transform3D(tilt, MossShape.ground(x, z) + Vector3.UP * 11.0))
	Props.scatter(self, Toon.cone(1.6, 0.9, 26.0), look, places, 110.0, false)
	_shafts = look


func _process(delta: float) -> void:
	# No sunbeams at night or in the rain.
	var bright := 0.0 if WorldSky.is_dark() or WorldSky.raining_here else 0.07
	_shafts.albedo_color.a = move_toward(_shafts.albedo_color.a, bright, delta * 0.03)
