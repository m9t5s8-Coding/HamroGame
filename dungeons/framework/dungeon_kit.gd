class_name DungeonKit
## Stone rooms, ramps and trim for dungeons, built from boxes.

const FLOOR := Color("4f7480")
const WALL := Color("3d5b6b")
const TRIM := Color("8a7a4e")
const WALL_THICK := 1.0

## Each dungeon sets these before building.
static var wall_colour := WALL
static var floor_colour := FLOOR


static func block(parent: Node3D, from: Vector3, to: Vector3, colour := wall_colour, grid := 0.25) -> StaticBody3D:
	var size := (to - from).abs()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = (from + to) * 0.5
	var mesh := MeshInstance3D.new()
	mesh.mesh = Props.box_mesh(size)
	mesh.material_override = Toon.material(colour, grid)
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


static func floor_slab(parent: Node3D, x0: float, x1: float, z0: float, z1: float, y: float, colour := floor_colour) -> void:
	block(parent, Vector3(x0, y - 1.0, z0), Vector3(x1, y, z1), colour, 0.5)


## A wall along X or Z with doorways. Each door is Vector3(centre, width, sill height).
static func wall(parent: Node3D, along_x: bool, at: float, start: float, end: float, bottom: float, top: float, doors: Array[Vector3] = [], door_height := 4.6) -> void:
	var here := start
	for door in doors:
		_piece(parent, along_x, at, here, door.x - door.y * 0.5, bottom, top)
		_piece(parent, along_x, at, door.x - door.y * 0.5, door.x + door.y * 0.5, door.z + door_height, top)
		if door.z > bottom:
			_piece(parent, along_x, at, door.x - door.y * 0.5, door.x + door.y * 0.5, bottom, door.z)
		here = door.x + door.y * 0.5
	_piece(parent, along_x, at, here, end, bottom, top)


static func _piece(parent: Node3D, along_x: bool, at: float, start: float, end: float, bottom: float, top: float) -> void:
	if end - start < 0.05 or top - bottom < 0.05:
		return
	var half := WALL_THICK * 0.5
	if along_x:
		block(parent, Vector3(start, bottom, at - half), Vector3(end, top, at + half))
	else:
		block(parent, Vector3(at - half, bottom, start), Vector3(at + half, top, end))


## A sloping floor between two edge midpoints.
static func ramp(parent: Node3D, from: Vector3, to: Vector3, width: float) -> void:
	var length := from.distance_to(to)
	var body := block(parent, Vector3(-width * 0.5, -0.5, -length * 0.5), Vector3(width * 0.5, 0.5, length * 0.5), floor_colour, 0.5)
	var direction := (to - from).normalized()
	body.basis = Basis.looking_at(direction)
	body.position = (from + to) * 0.5 - body.basis.y * 0.5


static func lantern(parent: Node3D, at: Vector3, reach := 11.0) -> void:
	Toon.part(parent, Toon.cone(0.02, 0.02, 1.2), TRIM, at + Vector3.UP * 0.8)
	var glass := Toon.part(parent, Toon.sphere(0.24), Color.WHITE, at)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffd98a")
	glass.material_override = glow
	Toon.part(parent, Toon.cone(0.3, 0.1, 0.18), TRIM, at + Vector3.UP * 0.27)
	var light := OmniLight3D.new()
	light.light_color = Color("ffc878")
	light.light_energy = 2.0
	light.omni_range = reach
	light.position = at
	parent.add_child(light)
