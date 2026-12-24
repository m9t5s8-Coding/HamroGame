class_name Npc
extends Node3D
## A person who can be talked to. Lines come from a JSON file in data/dialogue.

@export var npc_id := ""
@export var display_name := "Jorun Vask"
@export_file("*.json") var dialogue := ""
@export var coat := Color("4f6d5a")
@export var hair := Color("b9b4a8")
@export var skin := Color("c98f68")
@export var scarf := Color("8a4b34")
@export var height := 1.0
## Jorun's right sleeve is pinned up short.
@export var one_handed := true
@export var beard := true

## Solid people block the way. Villagers step aside instead.
var solid := true

var use: Interactable
var _head: Node3D
var _body: Node3D
var _legs: Array[Node3D] = []
var _home_yaw := 0.0
var _player: Player


func _ready() -> void:
	add_to_group(&"npcs")
	_home_yaw = rotation.y
	_build()
	use = Interactable.new()
	use.prompt = "Talk to %s" % display_name.get_slice(" ", 0)
	use.interacted.connect(func(_who: Player) -> void: _talk())
	add_child(use)
	if not solid:
		return
	var blocker := StaticBody3D.new()
	blocker.collision_layer = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	blocker.add_child(shape)
	add_child(blocker)


func _talk() -> void:
	EventBus.dialogue_requested.emit(dialogue)


func _process(delta: float) -> void:
	_look_at_player(delta)
	_breathe()


func _near_player(reach: float) -> bool:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player != null and _player.global_position.distance_to(global_position) < reach


func _look_at_player(delta: float) -> void:
	var yaw := _home_yaw
	if _near_player(5.0):
		var offset := _player.global_position - global_position
		yaw = atan2(-offset.x, -offset.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-5.0 * delta))


func _breathe() -> void:
	var breath := sin(Time.get_ticks_msec() * 0.002 + get_instance_id() % 7)
	_body.scale = Vector3(1.0, 1.0 + breath * 0.008, 1.0) * height
	_head.rotation.z = breath * 0.03


func _build() -> void:
	_body = Node3D.new()
	_body.scale = Vector3.ONE * height
	add_child(_body)
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.13 * side, 0.8, 0)
		_body.add_child(hip)
		Toon.part(hip, Toon.capsule(0.1, 0.85), Color("453a35"), Vector3(0, -0.38, 0))
		_legs.append(hip)
	Toon.part(_body, Toon.cone(0.36, 0.23, 0.95), coat, Vector3(0, 1.0, 0))
	Toon.part(_body, Toon.cone(0.33, 0.34, 0.08), Color("d79a4e"), Vector3(0, 0.88, 0))
	Toon.part(_body, Toon.cone(0.34, 0.14, 0.24), scarf, Vector3(0, 1.45, 0))
	Toon.part(_body, Toon.capsule(0.085, 0.68), coat, Vector3(-0.36, 1.13, 0), Vector3(0, 0, -12))
	Toon.part(_body, Toon.sphere(0.09), skin, Vector3(-0.44, 0.78, 0))
	if one_handed:
		Toon.part(_body, Toon.capsule(0.09, 0.36), coat, Vector3(0.32, 1.27, 0), Vector3(0, 0, 16))
	else:
		Toon.part(_body, Toon.capsule(0.085, 0.68), coat, Vector3(0.36, 1.13, 0), Vector3(0, 0, 12))
		Toon.part(_body, Toon.sphere(0.09), skin, Vector3(0.44, 0.78, 0))
	_head = Node3D.new()
	_head.position = Vector3(0, 1.55, 0)
	_body.add_child(_head)
	Toon.part(_head, Toon.sphere(0.21), skin, Vector3(0, 0.18, 0))
	Toon.part(_head, Toon.sphere(0.225), hair, Vector3(0, 0.23, 0.05))
	if beard:
		Toon.part(_head, Toon.cone(0.0, 0.15, 0.3), hair, Vector3(0, 0.0, -0.13), Vector3(12, 0, 0))
	else:
		Toon.part(_head, Toon.sphere(0.11), hair, Vector3(0, 0.4, 0.13))
	for side: float in [-1.0, 1.0]:
		Toon.part(_head, Toon.sphere(0.032), Color("20263a"), Vector3(0.078 * side, 0.18, -0.19), Vector3.ZERO, Vector3(0.9, 1.2, 0.5))
