class_name ChordField
extends Node3D
## A Chord in the world. What it does depends on ChordData.behaviour.

const STORM_REACH := 9.0
const STORM_JUMPS := 5
const SPREAD_TIME := 3.6

var chord: ChordData
var caster: Player
var pulses := 0
## Usually the Chord's own, larger when it spreads over a conducting pool.
var radius := 4.0
var duration := 6.0
## Feet above this, measured from the field, are safe from its shock.
var safe_height := 0.3

var _age := 0.0
var _next_pulse := 0.4
var _disc: MeshInstance3D
var _clouds: Array[MeshInstance3D] = []


static func spawn(parent: Node, at: Vector3, data: ChordData, by: Player, over: WaterPool = null) -> ChordField:
	var field := ChordField.new()
	field.radius = over.radius if over else data.radius
	field.safe_height = 0.3 - over.depth if over else 0.3
	field.duration = SPREAD_TIME if over else data.duration
	field.chord = data
	field.caster = by
	parent.add_child(field)
	field.global_position = (WaterPool.surface(over.global_position) if over else at) + Vector3.UP * 0.02
	Sfx.play(Tone.SOUNDS[data.a], at)
	Sfx.play(Tone.SOUNDS[data.b], at)
	EventBus.chord_formed.emit(data)
	return field


## True while a Mist Veil hides this point.
static func is_veiled(tree: SceneTree, point: Vector3) -> bool:
	for field: ChordField in tree.get_nodes_in_group(&"chords"):
		if field.chord.behaviour == ChordData.Behaviour.VEIL and field.contains(point):
			return true
	return false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(&"chords")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = chord.shader
	material.render_priority = 1
	_disc = MeshInstance3D.new()
	_disc.mesh = plane
	_disc.material_override = material
	add_child(_disc)
	if chord.behaviour == ChordData.Behaviour.VEIL:
		_build_clouds()


func contains(point: Vector3, height := 2.0) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length() <= radius and offset.y < height


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
	elif _age >= _next_pulse and _age < duration - 0.2:
		_next_pulse += chord.interval
		pulses += 1
		match chord.behaviour:
			ChordData.Behaviour.PULSE: _pulse()
			ChordData.Behaviour.STORM: _storm()


## Live Water: shocks everyone standing in it.
func _pulse() -> void:
	Sfx.play(&"zap", global_position, -5.0, 1.25)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if contains(enemy.global_position):
			enemy.soak(1.5)
			_shock(enemy)
	# A jump clears the pulse.
	if caster and contains(caster.global_position, safe_height):
		var hit := HitInfo.new()
		hit.source = self
		hit.unblockable = true
		hit.power = caster.health.maximum * chord.self_harm / DamageCalc.mitigation(GameState.defence())
		caster.hurtbox.receive(hit)


## Stormline: one bolt jumps from enemy to enemy along the wind.
func _storm() -> void:
	var from := global_position + Vector3.UP * 1.0
	var struck: Array[Enemy] = []
	for jump in STORM_JUMPS:
		var next: Enemy = null
		var closest := STORM_REACH
		for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
			var gap := enemy.hurtbox.global_position.distance_to(from)
			if gap < closest and not struck.has(enemy):
				closest = gap
				next = enemy
		if next == null:
			break
		struck.append(next)
		var to := next.hurtbox.global_position
		Bolt.spawn(get_parent(), from, to, Tone.COLOURS[Tone.Type.VOLT], 0.09, 0.45)
		from = to
		_shock(next)
	if not struck.is_empty():
		Sfx.play(&"zap", global_position, 0.0, 1.0)


func _shock(enemy: Enemy) -> void:
	var hit := caster.make_hit(chord.multiplier, chord.composure, true)
	hit.from_volt = true
	enemy.hurtbox.receive(hit)
	Burst.spawn(get_parent(), enemy.hurtbox.global_position, Color("e6d8ff"), 8, 6.0, 0.07)


func _build_clouds() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.88, 0.97, 0.97, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 11:
		var puff := MeshInstance3D.new()
		puff.mesh = Toon.sphere(randf_range(0.7, 1.2))
		puff.material_override = material
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var around := Vector2.from_angle(TAU * i / 11.0) * radius * randf_range(0.35, 0.95)
		puff.position = Vector3(around.x, randf_range(0.4, 1.0), around.y)
		add_child(puff)
		_clouds.append(puff)


func _process(_delta: float) -> void:
	var grow := ease(clampf(_age / 0.2, 0.0, 1.0), 0.3)
	var strength := clampf((duration - _age) / 0.4, 0.0, 1.0)
	_disc.scale = Vector3(grow, 1.0, grow)
	_disc.set_instance_shader_parameter("strength", strength)
	if chord.behaviour != ChordData.Behaviour.VEIL:
		_disc.set_instance_shader_parameter("charge", 1.0 - clampf((_next_pulse - _age) / chord.interval, 0.0, 1.0))
	for i in _clouds.size():
		_clouds[i].scale = Vector3.ONE * maxf(grow * strength * (1.0 + 0.12 * sin(_age * 1.7 + i)), 0.01)
