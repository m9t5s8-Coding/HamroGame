class_name Kaathu
extends Node3D
## The village of round houses. The ruin in the west is built from the same plan.

## Offsets from the middle: x, z, size.
const HOUSES: Array[Vector3] = [Vector3(0, -22, 4.4), Vector3(19, -11, 3.4), Vector3(20, 10, 3.6), Vector3(-20, 9, 3.4), Vector3(-19, -12, 3.7)]
const WALL := Color("a98a68")
const ROOF := Color("4f7a52")
const CLOTHS: Array[Color] = [Color("d9a441"), Color("4f8fa0"), Color("b5563c"), Color("c8d96f")]
const LOST_COLOUR := Color("d94f8f")

const PLACES: Dictionary[String, Vector2] = {
	"fire_1": Vector2(2.6, 65), "fire_2": Vector2(-2.8, 64), "fire_3": Vector2(-1.2, 58.6), "fire_4": Vector2(3.0, 59.6),
	"hall": Vector2(2.2, 46.4), "vats": Vector2(13.0, 57.6), "stall": Vector2(12.6, 68.4), "hearthside": Vector2(-4.0, 60.6),
	"tree": Vector2(-12.4, 70.2), "loom": Vector2(-12.0, 54.8), "south": Vector2(3.4, 76), "north": Vector2(-4.6, 48.6),
	"in:hall": Vector2(0, 45.2), "in:a": Vector2(14.6, 53.6), "in:b": Vector2(16.0, 73.8), "in:c": Vector2(-15.6, 68.8), "in:d": Vector2(-14.6, 52.8),
	"wander": Vector2(4, 70),
}

static var _town: Town

var _cloths: Array[MeshInstance3D] = []
var _fire: OmniLight3D


static func town() -> Town:
	if _town == null:
		_town = Town.new()
		_town.places = PLACES
		_town.centre = MossShape.VILLAGE
		_town.ring_radius = 9.5
		_town.ground = func(at: Vector2) -> Vector3: return MossShape.ground(at.x, at.y)
	return _town


func _ready() -> void:
	var middle := MossShape.ground(MossShape.VILLAGE.x, MossShape.VILLAGE.y)
	for i in HOUSES.size():
		var plan := HOUSES[i]
		var at := middle + Vector3(plan.x, 0, plan.y)
		_house(at, plan.z, atan2(-plan.x, -plan.y))
		# Each one leans against a living trunk.
		var back := Vector3(plan.x, 0, plan.y).normalized() * (plan.z + 1.6)
		_trunk(at + back, 1.7, 30.0)
	for angle: float in [0.5, 1.9, 3.6, 5.2]:
		Props.lamp(self, middle + Vector3(cos(angle), 0, sin(angle)) * 12.6)
	_build_fire(middle)
	_build_cloths(middle)
	_build_vats(middle)


func _house(at: Vector3, radius: float, yaw: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	add_child(root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = radius
	form.height = 6.0
	shape.shape = form
	shape.position.y = 2.0
	body.add_child(shape)
	root.add_child(body)
	Toon.part(root, Toon.cone(radius * 1.02, radius * 0.92, 4.2), WALL, Vector3(0, 1.4, 0))
	for i in 9:
		var angle := TAU * i / 9.0 + 0.35
		Toon.part(root, Toon.capsule(0.16, 4.4), Color("6a5340"), Vector3(sin(angle), 0, cos(angle)) * radius + Vector3.UP * 1.5, Vector3(0, rad_to_deg(angle), 0))
	Toon.part(root, Toon.cone(radius * 1.35, radius * 0.5, 1.5), ROOF, Vector3(0, 4.1, 0))
	Toon.part(root, Toon.cone(radius * 0.7, 0.1, 1.6), ROOF.lightened(0.15), Vector3(0, 5.4, 0))
	# The front faces local -Z, towards the middle.
	Toon.part(root, Toon.cone(0.85, 0.7, 2.3), Color("3b2f42"), Vector3(0, 1.15, radius * 0.93), Vector3.ZERO, Vector3(1, 1, 0.25))
	for side: float in [-0.75, 0.75]:
		Toon.part(root, Toon.sphere(0.42), Color.WHITE, Vector3(sin(side) * radius * 0.96, 2.2, cos(side) * radius * 0.96), Vector3(0, rad_to_deg(side), 0), Vector3(1, 1, 0.3)).material_override = Props.window_material()


func _trunk(at: Vector3, radius: float, tall: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = radius
	form.height = tall
	shape.shape = form
	shape.position.y = tall * 0.5 - 1.0
	body.add_child(shape)
	add_child(body)
	Toon.part(body, Toon.cone(radius * 1.25, radius * 0.75, tall), MossTerrain.BARK, Vector3(0, tall * 0.5 - 1.0, 0))
	var crown := Toon.part(body, Toon.sphere(1.0), MossTerrain.LEAF, Vector3(0, tall, 0), Vector3.ZERO, Vector3(9, 3.2, 8.5))
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_fire(middle: Vector3) -> void:
	for i in 9:
		var angle := TAU * i / 9.0
		Toon.part(self, Toon.sphere(0.3), Color("7f7a86"), middle + Vector3(cos(angle), 0.1, sin(angle)) * 1.1, Vector3(0, i * 40, 0), Vector3(1, 0.7, 1))
	for i in 3:
		Toon.part(self, Toon.cone(0.3 - i * 0.07, 0.0, 0.9 + i * 0.25), [Color("ff8a3c"), Color("ffb347"), Color("ffe08a")][i], middle + Vector3(0.08 * i - 0.1, 0.5, 0.1 - 0.08 * i))
	_fire = OmniLight3D.new()
	_fire.light_color = Color("ffa550")
	_fire.omni_range = 13.0
	_fire.position = middle + Vector3.UP * 1.4
	add_child(_fire)


## Dyed cloth on lines between the houses. One colour is missing until the dyer finds it.
func _build_cloths(middle: Vector3) -> void:
	for line in HOUSES.size():
		var from := HOUSES[line]
		var to := HOUSES[(line + 1) % HOUSES.size()]
		var a := middle + Vector3(from.x, 0, from.y) * 0.78 + Vector3.UP * 5.6
		var b := middle + Vector3(to.x, 0, to.y) * 0.78 + Vector3.UP * 5.6
		for i in 6:
			var t := (i + 0.7) / 6.6
			var at := a.lerp(b, t) + Vector3.DOWN * sin(t * PI) * 0.9
			var cloth := Toon.part(self, Props.box_mesh(Vector3(1.1, 1.7, 0.05)), CLOTHS[(i + line) % 4], at, Vector3(0, rad_to_deg(atan2(-(b - a).z, (b - a).x)), 0))
			cloth.set_meta(&"plain", CLOTHS[(i + line) % 4])
			_cloths.append(cloth)


func _build_vats(middle: Vector3) -> void:
	for i in 3:
		var at := middle + Vector3(14.6 + 0.2 * i, 0, -7.4 + i * 1.7)
		Toon.part(self, Toon.cone(0.7, 0.75, 0.9), Color("6a5340"), at + Vector3.UP * 0.45)
		Toon.part(self, Toon.cone(0.64, 0.64, 0.06), CLOTHS[i], at + Vector3.UP * 0.88)
	var counter := middle + Vector3(14.6, 0, 7.4)
	Props.box(self, Vector3(1.0, 1.0, 2.6), Color("6a5340"), counter, 0.35)
	Toon.part(self, Props.box_mesh(Vector3(0.7, 0.12, 0.8)), CLOTHS[1], counter + Vector3(0, 1.06, 0.4), Vector3(0, 20, 0))


func show_lost_colour(found: bool) -> void:
	for i in _cloths.size():
		_cloths[i].material_override = Toon.material(LOST_COLOUR if found and i % 3 == 1 else _cloths[i].get_meta(&"plain"), 0.0, 0.25)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_fire.light_energy = 1.5 + 0.3 * sin(t * 9.0) + 0.2 * sin(t * 23.0)
	for i in _cloths.size():
		_cloths[i].rotation.x = 0.13 * sin(t * 1.4 + i * 0.8)
