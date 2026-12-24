class_name TelegraphDisc
extends MeshInstance3D
## Floor warning for an enemy attack.

const SHADER := preload("res://shaders/telegraph.gdshader")

static var _material: ShaderMaterial


static func _shared() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.render_priority = 2
	return _material


## The player can choose another warning colour in the settings.
static func set_colour(colour: Color) -> void:
	_shared().set_shader_parameter("colour", colour)


static func spawn(parent: Node, at: Vector3, radius: float, half_angle := 3.2) -> TelegraphDisc:
	var disc := TelegraphDisc.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	disc.mesh = plane
	disc.material_override = _shared()
	disc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(disc)
	disc.move_to(at)
	disc.set_instance_shader_parameter("half_angle", half_angle)
	return disc


func move_to(at: Vector3) -> void:
	global_position = WaterPool.surface(at) + Vector3.UP * 0.05


func set_progress(value: float) -> void:
	set_instance_shader_parameter("progress", clampf(value, 0.0, 1.0))
