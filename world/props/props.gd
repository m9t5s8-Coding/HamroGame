class_name Props
## Simple building blocks for villages and countryside, made in code until real models exist.

const STONE := Color("a9a390")
const TIMBER := Color("8a5a3c")
const PLASTER := Color("ead9b8")
const SLATE := Color("55657c")
const BRONZE := Color("d79a4e")

static var _window: StandardMaterial3D


static func set_window_glow(amount: float) -> void:
	window_material().albedo_color = Color("3c4a5e").lerp(Color("ffd98a"), amount)


static func window_material() -> StandardMaterial3D:
	if _window == null:
		_window = StandardMaterial3D.new()
		_window.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_window.albedo_color = Color("3c4a5e")
	return _window


static func box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## A box, solid by default. Position is the centre of its base.
static func box(parent: Node3D, size: Vector3, colour: Color, at: Vector3, yaw := 0.0, solid := true) -> Node3D:
	var root := Node3D.new()
	root.position = at + Vector3.UP * size.y * 0.5
	root.rotation.y = yaw
	parent.add_child(root)
	Toon.part(root, box_mesh(size), colour)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = size
		shape.shape = form
		body.add_child(shape)
		root.add_child(body)
	return root


static func window(parent: Node3D, at: Vector3) -> void:
	Toon.part(parent, box_mesh(Vector3(1.1, 1.2, 0.1)), TIMBER, at)
	Toon.part(parent, box_mesh(Vector3(0.85, 0.95, 0.14)), Color.WHITE, at).material_override = window_material()


## Stone below, timber balcony above, slate roof. The front faces local +Z.
static func house(parent: Node3D, at: Vector3, yaw: float, size := Vector3(7, 5.6, 6), plaster := PLASTER) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	parent.add_child(root)
	var ground := size.y * 0.5
	var front := size.z * 0.5
	box(root, Vector3(size.x, ground + 1.0, size.z), STONE, Vector3(0, -1.0, 0))
	box(root, Vector3(size.x + 0.5, size.y - ground, size.z + 0.5), plaster, Vector3(0, ground, 0))
	for side: float in [-1.0, 1.0]:
		for depth: float in [-1.0, 1.0]:
			box(root, Vector3(0.28, size.y - ground, 0.28), TIMBER, Vector3(side * (size.x + 0.5) * 0.5, ground, depth * (front + 0.25)), 0.0, false)
		window(root, Vector3(side * size.x * 0.27, ground + 1.35, front + 0.27))
		window(root, Vector3(side * size.x * 0.27, ground + 1.35, -front - 0.27))
	box(root, Vector3(size.x + 0.9, 0.25, size.z + 0.9), TIMBER, Vector3(0, ground - 0.12, 0), 0.0, false)
	# Balcony with drying grain.
	box(root, Vector3(size.x * 0.8, 0.14, 1.1), TIMBER, Vector3(0, ground, front + 0.75), 0.0, false)
	box(root, Vector3(size.x * 0.8, 0.1, 0.1), TIMBER, Vector3(0, ground + 0.75, front + 1.25), 0.0, false)
	for i in 5:
		Toon.part(root, Toon.cone(0.05, 0.16, 0.5), Color("e3b64c"), Vector3((i - 2) * size.x * 0.17, ground + 0.5, front + 1.27))
	# Door and roof.
	Toon.part(root, box_mesh(Vector3(1.4, 2.2, 0.12)), Color("6b4630"), Vector3(0, 1.1, front + 0.02))
	Toon.part(root, Toon.sphere(0.07), BRONZE, Vector3(0.48, 1.05, front + 0.12))
	var roof := PrismMesh.new()
	roof.size = Vector3(size.x + 1.8, 2.3, size.z + 1.6)
	Toon.part(root, roof, SLATE, Vector3(0, size.y + 1.15, 0))
	box(root, Vector3(0.35, 0.25, size.z + 1.8), SLATE.darkened(0.2), Vector3(0, size.y + 2.15, 0), 0.0, false)
	return root


static func lamp(parent: Node3D, at: Vector3) -> OmniLight3D:
	Toon.part(parent, Toon.cone(0.08, 0.06, 2.6), TIMBER, at + Vector3.UP * 1.3)
	Toon.part(parent, box_mesh(Vector3(0.36, 0.46, 0.36)), Color.WHITE, at + Vector3.UP * 2.7).material_override = window_material()
	Toon.part(parent, Toon.cone(0.34, 0.05, 0.22), SLATE, at + Vector3.UP * 3.03)
	var light := OmniLight3D.new()
	light.light_color = Color("ffc870")
	light.omni_range = 11.0
	light.light_energy = 1.6
	light.position = at + Vector3.UP * 2.8
	parent.add_child(light)
	return light


## One MultiMesh draws every copy of a part in a single call.
static func scatter(parent: Node3D, mesh: Mesh, material: Material, places: Array[Transform3D], reach := 0.0, shadows := true) -> void:
	if places.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.visibility_range_end = reach
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
