class_name RootSinger
extends Node3D
## One of Sylvane's three singers. When they sing, they are telling her what comes next.
## Strike them in the order they sang.

signal struck(part: int)

var part := 0
var calling := false

var _light: OmniLight3D
var _glow: StandardMaterial3D
var _head: Node3D
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group(&"singers")
	var colour: Color = [Color("4f8fa0"), Color("c8d96f"), Color("a78be0")][part]
	Toon.part(self, Toon.cone(1.0, 0.6, 1.0), RootWay.BARK, Vector3(0, 0.5, 0))
	Toon.part(self, Toon.cone(0.5, 0.26, 1.4), colour, Vector3(0, 1.6, 0))
	_head = Node3D.new()
	_head.position.y = 2.35
	add_child(_head)
	Toon.part(_head, Toon.sphere(0.27), Color("d9c9a8"), Vector3(0, 0.18, 0))
	Toon.part(_head, Toon.sphere(0.3), MossTerrain.LEAF, Vector3(0, 0.28, 0.08))
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# How many marks they wear is their place in the choir, so colour is never the only sign.
	for i in part + 1:
		var mark := Toon.part(self, Toon.sphere(0.12), Color.WHITE, Vector3((i - part * 0.5) * 0.34, 1.5, -0.55))
		mark.material_override = _glow
	_light = OmniLight3D.new()
	_light.light_color = colour.lightened(0.4)
	_light.omni_range = 7.0
	_light.position = Vector3(0, 2.6, -1.0)
	add_child(_light)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.25
	torus.outer_radius = 1.4
	_ring.mesh = torus
	_ring.material_override = _glow
	_ring.position.y = 0.1
	add_child(_ring)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var solid := CollisionShape3D.new()
	var column := CylinderShape3D.new()
	column.radius = 0.6
	column.height = 3.0
	solid.shape = column
	solid.position.y = 1.5
	body.add_child(solid)
	add_child(body)
	var box := Hurtbox.new()
	box.team = Hurtbox.Team.ENEMY
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	box.add_child(shape)
	box.position.y = 1.2
	add_child(box)
	box.hit_received.connect(func(_hit: HitInfo) -> void: interrupt())


func call_out() -> void:
	calling = true
	Sfx.play(RootVoice.SOUNDS[part], global_position, 6.0)


func interrupt() -> void:
	if not calling:
		return
	calling = false
	Sfx.play(&"bell", global_position, 0.0, 1.0 + 0.2 * part)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 2.4, Color("ffe9a8"), 18, 5.0, 0.1)
	struck.emit(part)


func _process(delta: float) -> void:
	var blend := 1.0 - exp(-10.0 * delta)
	_light.light_energy = lerpf(_light.light_energy, 3.0 if calling else 0.4, blend)
	_glow.albedo_color = Color("fff3c4") if calling else Color("5a5468")
	_ring.visible = calling
	_ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.012))
	_head.rotation.x = lerpf(_head.rotation.x, 0.5 if calling else -0.25, blend)
