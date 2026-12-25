class_name Chest
extends Node3D
## Opens once and stays open. Its flag also keeps it empty after the dungeon is replayed.

var id := ""
var items: Array[StringName] = []
var chimes := 0
var dust := 0

var _lid: Node3D
var _use: Interactable


func _ready() -> void:
	add_to_group(&"chests")
	Props.box(self, Vector3(1.2, 0.6, 0.8), Color("8a5a36"), Vector3.ZERO)
	for side: float in [-0.42, 0.42]:
		Toon.part(self, Props.box_mesh(Vector3(0.1, 0.64, 0.86)), Props.BRONZE, Vector3(side, 0.32, 0))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.62, 0.4)
	add_child(_lid)
	Toon.part(_lid, Props.box_mesh(Vector3(1.26, 0.22, 0.86)), Color("a56b45"), Vector3(0, 0.1, -0.4))
	Toon.part(_lid, Toon.cone(0.1, 0.06, 0.16), Props.BRONZE, Vector3(0, 0.05, -0.86))
	_use = Interactable.new()
	_use.prompt = "Open the chest"
	_use.interacted.connect(func(_player: Player) -> void: open())
	add_child(_use)
	if is_opened():
		_use.enabled = false
		_lid.rotation.x = 1.9


func is_opened() -> bool:
	return GameState.has_flag(StringName("chest:" + id))


func open() -> void:
	if is_opened():
		return
	_use.enabled = false
	GameState.set_flag(StringName("chest:" + id))
	create_tween().tween_property(_lid, "rotation:x", 1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(&"bell", global_position, 0.0, 1.4)
	Burst.spawn(get_parent(), global_position + Vector3.UP, Color("ffd98a"), 26, 5.0, 0.09)
	for item in items:
		GameState.add_item(item)
	if chimes:
		GameState.add_chimes(chimes)
	if dust:
		GameState.add_dust(dust)
	SaveGame.save()
