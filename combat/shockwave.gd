class_name Shockwave
extends Node3D
## A ring that races outward along the floor. Jump it, or dash through.

var speed := 11.0
var max_radius := 15.0
var band := 0.9
var clear_height := 0.42
var hit: HitInfo
var radius := 1.0

var _done := false
var _wall: MeshInstance3D
var _target: Player


static func spawn(parent: Node, at: Vector3, info: HitInfo, reach: float) -> Shockwave:
	var wave := Shockwave.new()
	wave.hit = info
	wave.max_radius = reach
	parent.add_child(wave)
	wave.global_position = at
	return wave


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(&"shockwaves")
	_target = get_tree().get_first_node_in_group(&"player")
	_wall = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 0.55
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 72
	_wall.mesh = tube
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/shockwave.gdshader")
	material.render_priority = 3
	_wall.material_override = material
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.position.y = 0.45
	add_child(_wall)


func cancel() -> void:
	Burst.spawn(get_parent(), global_position + Vector3.UP * 0.5, Color("ffd98a"), 20, 8.0, 0.08)
	queue_free()


func _physics_process(raw_delta: float) -> void:
	radius += speed * raw_delta * GameFeel.enemy_tempo
	_wall.scale = Vector3(radius, 1.0, radius)
	_wall.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.75, 1.0, radius / max_radius))
	if radius >= max_radius:
		queue_free()
		return
	if _done or _target == null:
		return
	var offset := _target.global_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	if absf(distance - radius) < band * 0.5 and offset.y < clear_height:
		hit.knockback = Vector3(offset.x, 0.0, offset.z).normalized() * 8.0
		_done = _target.hurtbox.receive(hit)
