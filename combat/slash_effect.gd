class_name SlashEffect
extends MeshInstance3D
## A crescent drawn along the swing of one attack.

const SHADER := preload("res://shaders/slash.gdshader")
const STEPS := 28

static var _material: ShaderMaterial

var _age := 0.0
var _life := 0.2


static func spawn(parent: Node3D, attack: AttackData) -> void:
	var slash := SlashEffect.new()
	slash._life = attack.active + 0.14
	slash.mesh = _build(attack)
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	slash.material_override = _material
	slash.position = Vector3.UP * 1.0
	slash.rotation_degrees.z = attack.swing_tilt
	parent.add_child(slash)


static func _build(attack: AttackData) -> ArrayMesh:
	var outer := attack.reach + attack.radius * 0.6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in STEPS + 1:
		var u := float(i) / STEPS
		var angle := deg_to_rad(lerpf(attack.swing_from, attack.swing_to, u))
		var direction := Vector3(-sin(angle), 0.0, -cos(angle))
		tool.set_uv(Vector2(u, 0.0))
		tool.add_vertex(direction * outer * 0.45)
		tool.set_uv(Vector2(u, 1.0))
		tool.add_vertex(direction * outer)
	return tool.commit()


func _process(delta: float) -> void:
	_age += delta
	set_instance_shader_parameter("progress", minf(_age / _life, 1.0))
	if _age >= _life:
		queue_free()
