class_name Region
extends Arena
## An open region with a village: people, camps, stones, chests, a trader and a gate.

const SCENES: Dictionary[StringName, String] = {
	&"dhunvale": "res://world/regions/dhunvale/dhunvale.tscn",
	&"mossgrave": "res://world/regions/mossgrave/mossgrave.tscn",
}

@export var sky: WorldSky

var id: StringName
## Entry name to x, yaw, z.
var entries: Dictionary[StringName, Vector3] = {}
var town: Town
var gate: Stillgate
var camps: Array[EnemyCamp] = []
var villagers: Dictionary[String, Villager] = {}
var trade: TradeScreen


## Height and position of the ground. Every region overrides this.
func ground(x: float, z: float) -> Vector3:
	return Vector3(x, 0.0, z)


## Where the compass points for a quest that belongs to another region.
func way_out() -> Vector3:
	return Vector3.ZERO


func ground_at(point: Vector3) -> Vector3:
	return ground(point.x, point.z)


func _flat_distance(to: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(to)


func _place_player() -> void:
	var at := entries.get(GameState.entry, entries[&"village"]) as Vector3
	player.place_at(ground(at.x, at.z) + Vector3.UP * 0.1, at.y)
	camera_rig.yaw = at.y
	camera_rig.global_position = player.global_position


func _open_trade() -> void:
	trade = TradeScreen.new()
	trade.player = player
	get_node(^"UI").add_child(trade)


func _build_people(file: String) -> void:
	var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	for name_id: String in people:
		var villager := Villager.new()
		villager.town = town
		villager.setup(name_id, people[name_id])
		add_child(villager)
		villagers[name_id] = villager


func _add_camp(data: Array) -> void:
	var camp := EnemyCamp.new()
	camp.id = data[0]
	camp.roster = data[3]
	camp.arena = self
	camp.position = ground(data[1], data[2])
	add_child(camp)
	camps.append(camp)


func _add_stone(data: Array) -> void:
	var stone := HummingStone.new()
	stone.id = data[0]
	stone.tune = data[3]
	stone.position = ground(data[1], data[2])
	add_child(stone)


func _add_chest(chest_id: String, at: Vector3, yaw: float, items: Array, chimes: int, dust: int) -> Chest:
	var chest := Chest.new()
	chest.id = chest_id
	chest.items.assign(items)
	chest.chimes = chimes
	chest.dust = dust
	chest.position = at
	chest.rotation.y = yaw
	add_child(chest)
	return chest


func _use(prompt: String, at: Vector3, action: Callable) -> Interactable:
	var spot := Interactable.new()
	spot.prompt = prompt
	spot.position = at
	spot.interacted.connect(func(_who: Player) -> void: action.call())
	add_child(spot)
	return spot


func _counter(prompt: String, at: Vector3, mode: TradeScreen.Mode) -> void:
	_use(prompt, at, func() -> void: trade.open_as(mode))


func _spot(prompt: String, at: Vector3, dialogue: String) -> void:
	_use(prompt, at, func() -> void: EventBus.dialogue_requested.emit(dialogue))


## Where the current quest step points, or null.
func quest_target() -> Variant:
	var at: Variant = Quests.target()
	if at == null:
		return null
	if Quests.region() != id:
		return way_out()
	if at is String and villagers.has(at.trim_prefix("npc:")):
		return villagers[at.trim_prefix("npc:")].global_position
	if at is Array:
		return ground(at[0], at[1]) if at.size() == 2 else Vector3(at[0], at[1], at[2])
	return null


## Regions add their own actions and pass the rest here.
func _on_dialogue_action(action: String) -> void:
	if action.begins_with("trade:"):
		trade.open_as(TradeScreen.Mode.SHOP if action == "trade:shop" else TradeScreen.Mode.BENCH)
	elif action.begins_with("rest:"):
		_rest(float(action.trim_prefix("rest:")))
	elif action == "refill":
		player.refill()


func _rest(until: float) -> void:
	player.set_talking(true)
	await hud.fade_out()
	if not is_inside_tree():
		return
	GameState.hour = until
	GameState.entry = &"village"
	sky.set_raining(false)
	player.refill()
	SaveGame.save()
	hud.fade_in()
	player.set_talking(false)


func _after_defeat() -> void:
	for camp in camps:
		camp.sleep()
	_choose_return()
	_place_player()
	player.revive()


## Sets GameState.entry to where a defeated player wakes.
func _choose_return() -> void:
	GameState.entry = &"village"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_time"):
		GameState.hour = fposmod(GameState.hour + 3.0, 24.0)
	elif event.is_action_pressed(&"debug_rain"):
		sky.set_raining(not WorldSky.raining_here)
	else:
		super(event)
