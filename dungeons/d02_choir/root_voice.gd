class_name RootVoice
extends Node3D
## One of the three singers, grown into a seat. Sings until told that they may stop.

signal rested

const SOUNDS: Array[StringName] = [&"voice_low", &"voice_mid", &"voice_high"]

## 0 low, 1 middle, 2 high.
var part := 0
var flag: StringName
var player: Player

var _head: Node3D
var _use: Interactable
var _wait := 1.0
var _light: OmniLight3D


func _ready() -> void:
	var bark := Color("7a6656")
	for i in 7:
		var angle := PI * (i + 0.5) / 7.0
		Toon.part(self, Toon.cone(0.32, 0.05, 3.4), bark, Vector3(cos(angle) * 1.2, 1.3, sin(angle) * 0.8 + 0.1), Vector3(-14, 0, -cos(angle) * 16))
	Toon.part(self, Toon.cone(0.75, 0.5, 0.9), bark, Vector3(0, 0.4, 0))
	Toon.part(self, Toon.cone(0.46, 0.24, 1.3), [Color("4f8fa0"), Color("c8d96f"), Color("a78be0")][part], Vector3(0, 1.35, 0))
	_head = Node3D.new()
	_head.position = Vector3(0, 2.05, 0)
	add_child(_head)
	Toon.part(_head, Toon.sphere(0.24), Color("d9c9a8"), Vector3(0, 0.18, 0))
	Toon.part(_head, Toon.sphere(0.27), MossTerrain.LEAF, Vector3(0, 0.27, 0.07))
	Toon.part(_head, Toon.sphere(0.07), Color("3b2f42"), Vector3(0, 0.1, -0.22))
	_light = OmniLight3D.new()
	_light.light_color = Color("f3d98a")
	_light.omni_range = 9.0
	_light.position = Vector3(0, 2.6, -1.2)
	add_child(_light)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = 1.0
	form.height = 3.0
	shape.shape = form
	shape.position.y = 1.5
	body.add_child(shape)
	add_child(body)
	_use = Interactable.new()
	_use.position = Vector3(0, 0, -1.6)
	_use.prompt = "Tell them they may stop"
	_use.interacted.connect(func(_who: Player) -> void: rest())
	add_child(_use)
	_use.enabled = not is_resting()


func is_resting() -> bool:
	return GameState.has_flag(flag)


func rest() -> void:
	if is_resting():
		return
	_use.enabled = false
	GameState.set_flag(flag)
	Sfx.play(SOUNDS[part], global_position, 4.0, 0.8)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 2.0, Color("ffe9a8"), 40, 5.0, 0.1)
	GameState.add_xp_share(0.2)
	EventBus.happened.emit(String(flag))
	rested.emit()


func _process(delta: float) -> void:
	var singing := not is_resting()
	_head.rotation.x = lerpf(_head.rotation.x, 0.35 if singing else -0.6, 1.0 - exp(-3.0 * delta))
	_light.light_energy = 1.6 if singing else 0.5
	_wait -= delta
	if singing and _wait <= 0.0:
		_wait = 4.0
		if player.global_position.distance_to(global_position) < 34.0:
			Sfx.play(SOUNDS[part], global_position, 0.0)
