class_name ToneField
extends Node3D
## A Tone left in the world. Ember sets things alight. Tide soaks and slows, Volt waits for water,
## Gale pushes enemies out, stops projectiles and lifts jumps.

const SHADERS: Dictionary[Tone.Type, Shader] = {
	Tone.Type.TIDE: preload("res://shaders/tide_field.gdshader"),
	Tone.Type.VOLT: preload("res://shaders/volt_field.gdshader"),
	Tone.Type.GALE: preload("res://shaders/gale_field.gdshader"),
	Tone.Type.EMBER: preload("res://shaders/ember_field.gdshader"),
}
const MAX_FIELDS := 6
const WET_LINGER := 3.0
const GALE_ACCEL := 40.0

static var _active: Array[ToneField] = []

var tone := Tone.Type.TIDE
var radius := 3.5
var duration := 8.0
## Trails fade by themselves and never push out a field the player cast.
var is_trail := false
## Whoever laid it, so fires know whose they are.
var caster: Player

var _age := 0.0
var _disc: MeshInstance3D


static func active() -> Array[ToneField]:
	return _active.duplicate()


static func spawn(parent: Node, at: Vector3, type: Tone.Type, size := 3.5, lasts := 8.0, trail := false) -> ToneField:
	var field := ToneField.new()
	field.tone = type
	field.radius = size
	field.duration = lasts
	field.is_trail = trail
	parent.add_child(field)
	field.global_position = WaterPool.surface(at) + Vector3.UP * 0.03
	_active.append(field)
	var laid := _active.filter(func(other: ToneField) -> bool: return not other.is_trail)
	if not trail and laid.size() > (2 if GameState.perk(&"field_keep") > 0.0 else MAX_FIELDS):
		laid[0].fade_now()
	return field


static func any_at(point: Vector3) -> bool:
	return _active.any(func(field: ToneField) -> bool: return field.contains(point))


static func find_at(point: Vector3, type: Tone.Type) -> ToneField:
	for field in _active:
		if field.tone == type and field.contains(point):
			return field
	return null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = SHADERS[tone]
	_disc = MeshInstance3D.new()
	_disc.mesh = plane
	_disc.material_override = material
	add_child(_disc)


func _exit_tree() -> void:
	_active.erase(self)


## Used up by a Chord.
func consume() -> void:
	_active.erase(self)
	queue_free()


func fade_now() -> void:
	_active.erase(self)
	duration = minf(duration, _age + 0.4)


func contains(point: Vector3) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length() <= radius and absf(offset.y) < 2.0


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	if tone == Tone.Type.VOLT:
		return
	if tone == Tone.Type.EMBER:
		get_tree().call_group(&"brush", &"touch_fire", global_position, radius)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not contains(enemy.global_position):
			continue
		if tone == Tone.Type.TIDE:
			enemy.soak(WET_LINGER)
		elif tone == Tone.Type.EMBER:
			if caster and not enemy.is_burning():
				enemy.ignite(Tone.burn_from(caster.make_hit(1.0, 0.0, true)), 2.0)
		elif not enemy.is_heavy:
			var away := enemy.global_position - global_position
			away.y = 0.0
			enemy.velocity += away.normalized() * GALE_ACCEL * delta


func _process(_delta: float) -> void:
	var grow := ease(clampf(_age / 0.25, 0.0, 1.0), 0.3)
	_disc.scale = Vector3(grow, 1.0, grow)
	_disc.set_instance_shader_parameter("strength", clampf((duration - _age) / 0.4, 0.0, 1.0))
