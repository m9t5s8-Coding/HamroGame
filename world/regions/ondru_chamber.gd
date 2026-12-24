class_name OndruChamber
extends Arena
## The round cistern where Ondru keeps his memory.

@export var ondru: Ondru
@export var gate: Stillgate
@export var start_range := 11.0

var started := false

var _pool: WaterPool
var _water := 0.28
var _great_bell: Node3D


func _ready() -> void:
	super()
	ondru.set_level(GameState.level)
	ondru.released.connect(_on_released)
	ondru.phase_changed.connect(_on_phase_changed)
	ondru.rung_back.connect(_on_rung_back)
	_pool = find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is WaterPool)[0]
	_hang_great_bell()
	gate.set_open(false)
	gate.entered.connect(func() -> void: travel(gate.destination, &"gate"))
	hud.show_title("Cistern of the First Bell", "One toll")


func _physics_process(delta: float) -> void:
	if _pool.depth != _water:
		_pool.depth = move_toward(_pool.depth, _water, delta * 0.25)
	if started:
		return
	if player.global_position.distance_to(ondru.global_position) < start_range:
		begin()


func begin() -> void:
	started = true
	ondru.begin()
	hud.boss = ondru
	hud.show_title("")


func _on_phase_changed(phase: int) -> void:
	if phase == 2:
		_water = 0.75
		player.jump_scale = 0.8
		Sfx.play(&"splash", ondru.global_position, 6.0, 0.5)
	elif phase == 3:
		_great_bell.queue_free()
		GameFeel.shake(0.9)
		Sfx.play(&"toll", ondru.global_position, 8.0, 0.7)


func _on_rung_back() -> void:
	GameState.rings_back += 1
	if GameState.rings_back >= 3:
		GameState.set_flag(&"goal:d01_rang_back")


func _hang_great_bell() -> void:
	_great_bell = Node3D.new()
	add_child(_great_bell)
	_great_bell.position = Vector3(0, 9.5, -2)
	Toon.part(_great_bell, Toon.cone(1.5, 1.25, 0.4), Props.BRONZE)
	Toon.part(_great_bell, Toon.cone(1.25, 0.7, 1.7), Props.BRONZE, Vector3(0, 1.0, 0))
	Toon.part(_great_bell, Toon.cone(0.08, 0.08, 6.0), DungeonKit.TRIM, Vector3(0, 4.6, 0))


func _on_released() -> void:
	if not GameState.has_flag(&"ondru_released"):
		GameState.set_flag(&"ondru_released")
		GameState.add_item(&"clapper_charm")
		EventBus.happened.emit("ondru_released")
	hud.boss = null
	_water = 0.28
	player.jump_scale = 1.0
	if not GameState.has_flag(&"d01:fell"):
		GameState.set_flag(&"goal:d01_unbroken")
	var first := not GameState.has_flag(&"kite_cloak")
	GameState.set_flag(&"kite_cloak")
	SaveGame.save()
	player.hurtbox.invulnerable = true
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree():
		return
	hud.show_title("Recalled", "Someone closed the canal to stop a flood, and stayed.")
	await get_tree().create_timer(3.0, false).timeout
	if not is_inside_tree():
		return
	EventBus.dialogue_requested.emit(_results(first))
	gate.set_open(true)


func _results(first: bool) -> Dictionary:
	var gift := "You are given the Kite-cloak. There is wind for it on Kite Hill: jump and hold.\n" if first else ""
	return {"speaker": "Cistern of the First Bell", "start": [{"go": "a"}], "nodes": {"a": {"text": gift + FirstBellGoals.list(), "choices": [{"text": "Ride the water home."}]}}}


func _after_defeat() -> void:
	GameState.set_flag(&"d01:fell")
	# The checkpoint is directly outside: start the chamber again.
	get_tree().reload_current_scene()
