class_name SporeCloud
extends Node3D
## Heals enemies inside it. Gale blows it away and Ember burns it off.

const RADIUS := 3.0
const HEAL := 0.05

var _life := 6.0
var _puffs: Array[MeshInstance3D] = []


static func spawn(parent: Node, at: Vector3) -> SporeCloud:
	var cloud := SporeCloud.new()
	parent.add_child(cloud)
	cloud.global_position = at
	return cloud


func _ready() -> void:
	add_to_group(&"spores")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.95, 0.72, 0.4, 0.3)
	for i in 12:
		var puff := MeshInstance3D.new()
		puff.mesh = Toon.sphere(0.5 + 0.4 * fposmod(i * 0.37, 1.0))
		puff.material_override = look
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var around := Vector2.from_angle(i * 2.4) * RADIUS * sqrt((i + 0.5) / 12.0)
		puff.position = Vector3(around.x, 0.5 + 0.7 * fposmod(i * 0.61, 1.0), around.y)
		add_child(puff)
		_puffs.append(puff)


func _physics_process(delta: float) -> void:
	_life -= delta
	for field in ToneField.active():
		if field.tone in [Tone.Type.GALE, Tone.Type.EMBER] and field.global_position.distance_to(global_position) < field.radius + RADIUS * 0.6:
			Burst.spawn(get_parent(), global_position + Vector3.UP, Color("f3b266"), 24, 7.0, 0.14)
			Sfx.play(Tone.SOUNDS[field.tone], global_position, -4.0)
			queue_free()
			return
	if _life <= 0.0:
		queue_free()
		return
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_boss and enemy.global_position.distance_to(global_position) < RADIUS:
			enemy.health.heal(enemy.health.maximum * HEAL * delta)


func _process(_delta: float) -> void:
	for i in _puffs.size():
		_puffs[i].scale = Vector3.ONE * clampf(_life, 0.01, 1.0) * (1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.003 + i))
