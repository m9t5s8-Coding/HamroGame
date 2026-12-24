class_name Tolli
extends Node3D
## The village: houses, mill, hearth, bridge, kite-mast, and where everybody goes.

const RING := 8
const RING_RADIUS := 9.0
const CENTRE_HEIGHT := ValleyShape.VILLAGE_HEIGHT

## x, z, and yaw so that the front faces the square.
const HOUSES: Array[Vector3] = [Vector3(15, -17, -0.72), Vector3(24, -5, -1.37), Vector3(23, 12, -2.05), Vector3(14, 22, -2.6), Vector3(-2, 27, 3.1)]

const PLACES: Dictionary[String, Vector2] = {
	"hearth_1": Vector2(2.6, 1.4), "hearth_2": Vector2(-2.4, 2.0), "hearth_3": Vector2(0.6, -2.9), "hearth_4": Vector2(-2.6, -1.4), "hearth_5": Vector2(1.2, 2.9),
	"hall_door": Vector2(2.4, -16.2), "stall": Vector2(9.6, -7.6), "stall_side": Vector2(7.2, -10.2), "well": Vector2(-8.0, -8.2),
	"mill_porch": Vector2(-2.9, 12.6), "canal_side": Vector2(-10.6, 4.6), "bridge": Vector2(-10.6, -0.4), "loom": Vector2(16.6, 6.4),
	"kite_bench": Vector2(13.4, -10.2), "south_gate": Vector2(6.0, 18.0), "east_gate": Vector2(18.5, 3.0), "judge_tent": Vector2(5.0, 12.4),
	"in:a": Vector2(12.6, -14.0), "in:b": Vector2(20.0, -4.2), "in:c": Vector2(19.4, 10.2), "in:d": Vector2(11.8, 18.0), "in:e": Vector2(-1.8, 23.0),
	"wander": Vector2(4, 8),
}

var _wheel: Node3D
var _lamps: Array[OmniLight3D] = []
var _flying: Array[Node3D] = []
var _fire: OmniLight3D


static func place(id: String) -> Vector2:
	return PLACES[id]


static func ring_point(i: int) -> Vector2:
	return Vector2.from_angle(TAU * i / RING) * RING_RADIUS


## Everyone walks round the square on a ring, which keeps them clear of the buildings.
static func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var first := _nearest(from)
	var last := _nearest(to)
	var steps := posmod(last - first, RING)
	var direction := 1
	if steps > RING / 2:
		steps = RING - steps
		direction = -1
	if from.distance_to(to) > 5.0:
		for i in steps + 1:
			points.append(ring_point(first + i * direction))
	points.append(to)
	return points


static func _nearest(point: Vector2) -> int:
	return posmod(roundi(point.angle() / TAU * RING), RING)


static func floor_height(at: Vector2) -> float:
	return CENTRE_HEIGHT if at.length() < 30.0 else -100.0


func _ready() -> void:
	var y := Vector3.UP * CENTRE_HEIGHT
	var paints: Array[Color] = [Color("ead9b8"), Color("e8c9a0"), Color("d9dcc0"), Color("efd9c4"), Color("e5d3a8")]
	for i in HOUSES.size():
		var spot := HOUSES[i]
		Props.house(self, Vector3(spot.x, 0, spot.y) + y, spot.z, Vector3(7, 5.6, 6), paints[i])
	_build_hall(Vector3(0, 0, -23) + y)
	_build_mill(Vector3(-7.2, 0, 14) + y)
	_build_hearth(y)
	_build_bridge(y)
	_build_square(y)
	_build_kite_rock()
	for at: Vector3 in [Vector3(6, 0, -13), Vector3(-10, 0, -5), Vector3(12, 0, 5), Vector3(2.5, 0, 16), Vector3(-3.4, 0, -14)]:
		_lamps.append(Props.lamp(self, at + y))


func _process(delta: float) -> void:
	var dark := WorldSky.is_dark()
	for lamp in _lamps:
		lamp.visible = dark
	_fire.light_energy = (1.6 if dark else 0.5) + 0.2 * sin(Time.get_ticks_msec() * 0.013)
	if GameState.has_flag(&"ondru_released"):
		_wheel.rotation.x += delta * 0.7
	var flying := GameState.has_flag(&"did:kite_given")
	for i in _flying.size():
		_flying[i].visible = flying
		var t := Time.get_ticks_msec() * 0.0006 + i * 2.1
		_flying[i].position = Vector3(sin(t) * 9.0 + i * 11.0 - 8.0, 32.0 + sin(t * 1.7) * 2.5 + i * 2.0, cos(t * 0.8) * 7.0 - 12.0)
		_flying[i].rotation = Vector3(0.5, sin(t) * 0.6, sin(t * 2.3) * 0.25)


static func build_kite(parent: Node3D, colour: Color) -> Node3D:
	var kite := Node3D.new()
	parent.add_child(kite)
	var cloth := PrismMesh.new()
	cloth.size = Vector3(1.6, 1.0, 0.05)
	Toon.part(kite, cloth, colour, Vector3(0, 0.5, 0))
	Toon.part(kite, cloth, colour.lightened(0.35), Vector3(0, -0.5, 0), Vector3(0, 0, 180))
	for i in 4:
		Toon.part(kite, Toon.cone(0.02, 0.13, 0.26), Color("fff0d0"), Vector3(0.1 * sin(i * 1.6), -1.3 - i * 0.38, 0))
	return kite


func _build_hall(at: Vector3) -> void:
	var hall := Props.house(self, at, 0.0, Vector3(10, 6.4, 7), Color("d8b98f"))
	Toon.part(hall, Toon.cone(0.75, 0.4, 1.0), Props.BRONZE, Vector3(0, 9.6, 0))
	Toon.part(hall, Toon.cone(0.08, 0.08, 1.6), Props.TIMBER, Vector3(0, 10.4, 0))


func _build_mill(at: Vector3) -> void:
	var mill := Props.house(self, at, PI * 0.5, Vector3(6, 6.2, 5.4), Color("f0e2c4"))
	mill.name = "Mill"
	_wheel = Node3D.new()
	_wheel.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_wheel.position = Vector3(-11.6, CENTRE_HEIGHT + 0.5, 14)
	add_child(_wheel)
	Toon.part(_wheel, Toon.cone(0.25, 0.25, 2.8), Props.TIMBER, Vector3(0.6, 0, 0), Vector3(0, 0, 90))
	for i in 12:
		var angle := TAU * i / 12.0
		var spoke := Node3D.new()
		spoke.rotation.x = angle
		_wheel.add_child(spoke)
		Toon.part(spoke, Props.box_mesh(Vector3(0.14, 2.4, 0.14)), Props.TIMBER, Vector3(0, 1.2, 0))
		Toon.part(spoke, Props.box_mesh(Vector3(1.3, 0.55, 0.1)), Color("a56b45"), Vector3(0, 2.2, 0))
		Toon.part(spoke, Props.box_mesh(Vector3(0.16, 0.18, 1.3)), Props.TIMBER, Vector3(0, 2.35, 0.0))


func _build_hearth(y: Vector3) -> void:
	for i in 10:
		var angle := TAU * i / 10.0
		Toon.part(self, Toon.sphere(0.32), Color("8f8b80"), y + Vector3(cos(angle), 0.12, sin(angle)) * Vector3(1.1, 1, 1.1))
	for i in 3:
		Toon.part(self, Toon.capsule(0.11, 1.2), Color("5a3a28"), y + Vector3(0, 0.25, 0), Vector3(70, i * 60, 0))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffb347")
	for i in 4:
		Toon.part(self, Toon.cone(0.2, 0.0, 0.8), Color.WHITE, y + Vector3(0.18 * cos(i * 1.6), 0.6 + 0.1 * (i % 2), 0.18 * sin(i * 1.6))).material_override = glow
	_fire = OmniLight3D.new()
	_fire.light_color = Color("ffa64d")
	_fire.omni_range = 12.0
	_fire.position = y + Vector3.UP * 1.3
	add_child(_fire)
	for i in 3:
		var angle := TAU * i / 3.0 + 0.5
		Props.box(self, Vector3(2.0, 0.42, 0.5), Props.TIMBER, y + Vector3(cos(angle) * 4.0, 0, sin(angle) * 4.0), -angle + PI * 0.5)


func _build_bridge(y: Vector3) -> void:
	Props.box(self, Vector3(11.5, 0.3, 3.2), Props.TIMBER, y + Vector3(-15, -0.24, 0))
	for side: float in [-1.0, 1.0]:
		Props.box(self, Vector3(11.5, 0.12, 0.14), Props.TIMBER, y + Vector3(-15, 0.85, side * 1.6))
		for i in 5:
			Props.box(self, Vector3(0.18, 0.95, 0.18), Props.TIMBER, y + Vector3(-20 + i * 2.5, 0, side * 1.6), 0.0, false)


func _build_square(y: Vector3) -> void:
	# Market stall.
	var stall := Vector3(11.0, 0, -8.6) + y
	Props.box(self, Vector3(2.8, 0.95, 1.0), Props.TIMBER, stall, -0.9)
	for i in 4:
		Toon.part(self, Toon.sphere(0.2), [Color("e8743b"), Color("f2b84b"), Color("c4d65a"), Color("d95a4e")][i], stall + Vector3(-0.6 + 0.35 * i, 1.08, 0.75 - 0.42 * i))
	var awning := PrismMesh.new()
	awning.size = Vector3(3.4, 0.7, 2.0)
	Toon.part(self, awning, Color("d9543f"), stall + Vector3.UP * 2.7, Vector3(0, -51, 0))
	for side: float in [-1.0, 1.0]:
		Toon.part(self, Toon.cone(0.06, 0.06, 2.4), Props.TIMBER, stall + Vector3(side * 0.95, 1.2, side * -1.2))
	# Well.
	Toon.part(self, Toon.cone(0.9, 0.9, 0.9), Props.STONE, Vector3(-9.6, 0.45, -9.4) + y)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.9
	cylinder.height = 1.6
	shape.shape = cylinder
	body.add_child(shape)
	body.position = Vector3(-9.6, 0.8, -9.4) + y
	add_child(body)
	# The caravan judge's tent.
	var tent := PrismMesh.new()
	tent.size = Vector3(3.4, 2.4, 3.0)
	Toon.part(self, tent, Color("5b6fb5"), Vector3(6.8, 1.2, 14.6) + y, Vector3(0, -25, 0))
	# Strings of small flags across the square.
	var colours: Array[Color] = [Color("d9543f"), Color("f2b84b"), Color("4aa3a2"), Color("f5efe0")]
	for line: Array in [[Vector3(6, 2.7, -13), Vector3(12, 2.7, 5)], [Vector3(-10, 2.7, -5), Vector3(-3.4, 2.7, -14)], [Vector3(12, 2.7, 5), Vector3(2.5, 2.7, 16)]]:
		for i in range(1, 14):
			var t := i / 14.0
			var at: Vector3 = (line[0] as Vector3).lerp(line[1], t) - Vector3.UP * sin(PI * t) * 0.7 + y
			Toon.part(self, Toon.cone(0.0, 0.16, 0.34), colours[i % 4], at)


func _build_kite_rock() -> void:
	var centre := ValleyShape.ground(ValleyShape.KITE_ROCK.x, ValleyShape.KITE_ROCK.y)
	var rock := Color("a39a88")
	# Three normal jumps, then one that needs Gale.
	Props.box(self, Vector3(4, 2.4, 4), rock, centre + Vector3(-5.5, -1.0, 3.5), 0.3)
	Props.box(self, Vector3(4, 3.8, 4), rock.lightened(0.06), centre + Vector3(-4.5, -1.0, -1.2), -0.2)
	Props.box(self, Vector3(7, 5.2, 7), rock, centre + Vector3(1.6, -1.0, -1.6), 0.1)
	Props.box(self, Vector3(3.2, 7.7, 3.2), rock.lightened(0.1), centre + Vector3(3.6, -1.0, -3.4), 0.25)
	var mast := Node3D.new()
	mast.position = centre + Vector3(5.6, 0, -5.4)
	mast.rotation = Vector3(-0.1, 0, 0.2)
	add_child(mast)
	Toon.part(mast, Toon.cone(0.4, 0.16, 19.0), Props.TIMBER, Vector3(0, 9.0, 0))
	for i in 3:
		Toon.part(mast, Toon.cone(0.09, 0.09, 4.4 - i), Props.TIMBER, Vector3(0, 12.0 + i * 2.4, 0), Vector3(0, 0, 90))
	for i in 6:
		Toon.part(mast, Toon.cone(0.0, 0.22, 0.9), [Color("d9543f"), Color("f2b84b"), Color("4aa3a2")][i % 3], Vector3(-1.9 + i * 0.75, 11.5, 0))
	for colour: Color in [Color("e4572e"), Color("2ea8e0"), Color("f2c14e")]:
		var kite := build_kite(self, colour)
		kite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_flying.append(kite)


## Where the stuck kite hangs.
static func kite_spot() -> Vector3:
	return ValleyShape.ground(ValleyShape.KITE_ROCK.x, ValleyShape.KITE_ROCK.y) + Vector3(3.6, 6.7, -3.4)
