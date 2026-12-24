@tool
class_name Toon
## Builds greybox parts that share the toon shader.

const SHADER := preload("res://shaders/toon.gdshader")

static var _cache: Dictionary[String, ShaderMaterial] = {}


static func material(colour: Color, grid := 0.0, rim := 0.0) -> ShaderMaterial:
	var id := "%s|%.2f|%.2f" % [colour.to_html(), grid, rim]
	if not _cache.has(id):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter("albedo", colour)
		made.set_shader_parameter("grid_strength", grid)
		made.set_shader_parameter("rim", rim)
		_cache[id] = made
	return _cache[id]


static func part(parent: Node3D, mesh: Mesh, colour: Color, at := Vector3.ZERO,
		degrees := Vector3.ZERO, scaled := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material(colour, 0.0, 0.25)
	instance.position = at
	instance.rotation_degrees = degrees
	instance.scale = scaled
	parent.add_child(instance)
	return instance


static func sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh


static func capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	return mesh


static func cone(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 20
	return mesh


static func set_flash(root: Node, amount: float) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override is ShaderMaterial and mesh.material_override.shader == SHADER:
			mesh.set_instance_shader_parameter("flash", amount)
