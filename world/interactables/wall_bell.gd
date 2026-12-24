class_name WallBell
extends Node3D
## A bell the player can strike. Rung just as Ondru tolls, its echo staggers him.
## Once rung it needs time to settle, so ringing early wastes it.

signal rung(bell: WallBell)

const BRONZE := Color("d79a4e")
const DULL := Color("6d6a5e")

@export var pitch := 1.0
@export var settle_time := 9.0

## True while striking this bell would answer the boss.
var is_calling := false

var _settle := 0.0
var _swing := 0.0
var _pivot: Node3D
var _metal: MeshInstance3D
var _halo: MeshInstance3D
var _glow: StandardMaterial3D
var _parts: Array[Node] = []
## Starts see-through during the fade-in, so its shader is ready before the fight.
var _warm_up := 0.3


func _ready() -> void:
	add_to_group(&"bells")
	_build()
	_parts = find_children("*", "GeometryInstance3D", true, false)
	var box := Hurtbox.new()
	box.team = Hurtbox.Team.ENEMY
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	shape.shape = sphere
	box.add_child(shape)
	box.position.y = 1.1
	add_child(box)
	box.hit_received.connect(func(_hit: HitInfo) -> void: _ring())


func is_ready() -> bool:
	return _settle <= 0.0


func _ring() -> void:
	_swing = 1.0
	if not is_ready():
		Sfx.play(&"clang", global_position, -6.0, 0.6)
		return
	_settle = settle_time
	Sfx.play(&"bell", global_position, 5.0, pitch)
	rung.emit(self)
	is_calling = false


func _physics_process(delta: float) -> void:
	_settle = maxf(_settle - delta, 0.0)


func _process(delta: float) -> void:
	_swing = maxf(_swing - delta * 0.6, 0.0)
	_pivot.rotation.x = sin(Time.get_ticks_msec() * 0.012) * 0.5 * _swing
	_metal.material_override = Toon.material(BRONZE if is_ready() else DULL, 0.0, 0.5)
	_halo.visible = is_calling
	# See through the bell when the camera backs into it.
	var camera := get_viewport().get_camera_3d()
	_warm_up -= delta
	var close := _warm_up > 0.0 or camera != null and camera.global_position.distance_to(_pivot.global_position) < 2.8
	for part: GeometryInstance3D in _parts:
		part.transparency = 0.8 if close else 0.0
	if is_calling:
		_halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.02))


func _build() -> void:
	var stone := Color("4a6670")
	Toon.part(self, Toon.cone(0.09, 0.09, 2.0), stone, Vector3(0, 1.0, 0.55))
	Toon.part(self, Toon.cone(0.07, 0.07, 0.7), stone, Vector3(0, 1.85, 0.25), Vector3(90, 0, 0))
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, 1.8, 0)
	add_child(_pivot)
	_metal = Toon.part(_pivot, Toon.cone(0.42, 0.2, 0.62), BRONZE, Vector3(0, -0.45, 0))
	Toon.part(_pivot, Toon.sphere(0.11), Color("6b3e22"), Vector3(0, -0.78, 0))
	_halo = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.74
	_halo.mesh = ring
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color("ffe9a8")
	_halo.material_override = _glow
	_halo.position.y = 1.3
	add_child(_halo)
