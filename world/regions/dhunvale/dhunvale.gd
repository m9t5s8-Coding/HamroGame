class_name Dhunvale
extends Region
## The first open region: Tolli, the canal, the gate, camps, stones and testimonies.

const DOCK := Vector2(26, 112)
const ENTRIES: Dictionary[StringName, Vector3] = {
	&"village": Vector3(3.5, 0.0, 6.5),
	&"hall": Vector3(0, 0, -16.5),
	&"gate": Vector3(-20, PI, -129),
	&"dock": Vector3(26, 0.4, 106),
}
## id, x, z, enemies
const CAMPS: Array[Array] = [
	["canal_low", 2, -62, [0, 0]], ["canal_high", 8, -104, [1, 0, 0]],
	["orchard", -85, 15, [0, 0, 0]], ["marsh", 45, 92, [2, 2, 0]], ["far_marsh", 76, 98, [2, 1]],
]
const STONES: Array[Array] = [
	["hill", 111, -21, [0, 1, 2]], ["north", -72, -62, [2, 0, 1]], ["south", 72, 62, [1, 2, 0, 1]], ["terrace", -95, 62, [0, 2, 1, 2]],
	["reeds", -50, 88, [2, 1, 0]], ["ridge", 66, -72, [1, 0, 2, 2]],
]

var _terrain: ValleyTerrain
var _kite: Node3D
var _kite_use: Interactable
var _barge: RiverBarge
var _barge_use: Interactable
var ride: CanalRide

var _reached: Dictionary[String, bool] = {}


func _ready() -> void:
	id = &"dhunvale"
	GameState.region = id
	entries = ENTRIES
	town = Tolli.town()
	arena_radius = 160.0
	_terrain = ValleyTerrain.new()
	add_child(_terrain)
	add_child(Tolli.new())
	super()
	_place_player()
	_build_people("res://data/npcs.json")
	_build_places()
	GameState.changed.connect(_refresh)
	Quests.updated.connect(_refresh)
	EventBus.dialogue_action.connect(_on_dialogue_action)
	_refresh()
	if Quests.active.is_empty() and not Quests.is_done("kite"):
		Quests.start("kite")
	hud.show_title("Dhunvale", "The valley that hums")
	_open_trade()
	hud.lesson = Tutorial.new()
	hud.lesson.arena = self
	add_child(hud.lesson)
	Music.play(&"valley", 2)
	_refresh()
	if GameState.entry == &"canal":
		_ride_home()
	# Saves from before Mossgrave existed pick up the thread here.
	if Quests.is_done("water"):
		Quests.start("listening")


func ground(x: float, z: float) -> Vector3:
	return ValleyShape.ground(x, z)


func way_out() -> Vector3:
	return ground(DOCK.x, DOCK.y)


func _physics_process(_delta: float) -> void:
	if not _reached.has("source") and _flat_distance(ValleyShape.GATE) < 13.0:
		_reached["source"] = true
		EventBus.happened.emit("reach:source")
	player.can_glide = GameState.has_flag(&"kite_cloak") and _flat_distance(ValleyShape.KITE_HILL) < 62.0
	_kite.rotation.z = 0.35 + sin(Time.get_ticks_msec() * 0.004) * 0.12


func surface_at(point: Vector3) -> StringName:
	if absf(point.z) < 1.8 and absf(point.x + 15.0) < 5.9:
		return &"step_wood"
	return &"step_dirt" if ValleyShape.path_distance(point.x, point.z) < 1.8 else &"step_grass"


## The water carries the player from the gate to the village, once.
func _ride_home() -> void:
	GameState.entry = &"village"
	ride = CanalRide.new()
	ride.arena = self
	add_child(ride)
	hud.show_title("", "")
	EventBus.notice.emit("%s  step off" % InputLabel.of(&"jump"))
	await ride.finished
	hud.show_title("Water in Tolli", "")
	SaveGame.save()


func _build_places() -> void:
	gate = Stillgate.new()
	gate.destination = "res://dungeons/d01_cistern/first_bell_dungeon.tscn"
	gate.open_prompt = "Strike the gate"
	gate.position = ValleyShape.ground(ValleyShape.GATE.x, ValleyShape.GATE.y)
	add_child(gate)
	gate.entered.connect(func() -> void: EventBus.dialogue_requested.emit(FirstBellGoals.panel()))
	for data in CAMPS:
		_add_camp(data)
	for data in STONES:
		_add_stone(data)

	# The stuck kite.
	_kite = Tolli.build_kite(self, Color("e4572e"))
	_kite.position = Tolli.kite_spot() + Vector3.UP * 1.9
	_kite_use = Interactable.new()
	_kite_use.prompt = "Free the kite"
	_kite_use.position = Tolli.kite_spot()
	_kite_use.reach_up = 1.6
	add_child(_kite_use)
	_kite_use.interacted.connect(func(_who: Player) -> void:
		Sfx.play(&"wind", player.global_position)
		EventBus.happened.emit("kite_taken"))

	_add_chest("west", ground(-122, -22), 0.9, [&"twin_chime"], 60, 3)
	_add_chest("east", ground(122, 44), -2.2, [], 90, 6)
	_build_dock()
	_counter("Trade at Tam's stall", Vector3(10.2, ValleyShape.VILLAGE_HEIGHT, -8.0), TradeScreen.Mode.SHOP)
	var bench_at := Vector3(6.4, ValleyShape.VILLAGE_HEIGHT, -17.2)
	Props.box(self, Vector3(2.2, 0.9, 0.9), Props.TIMBER, bench_at)
	Toon.part(self, Props.box_mesh(Vector3(0.6, 0.22, 0.3)), Color("5a6068"), bench_at + Vector3(-0.5, 1.0, 0))
	Toon.part(self, Toon.cone(0.2, 0.09, 0.3), Props.BRONZE, bench_at + Vector3(0.5, 1.06, 0))
	_counter("Work at the bench", bench_at, TradeScreen.Mode.BENCH)
	_spot("Rest by the fire", Vector3(0, ValleyShape.VILLAGE_HEIGHT, 0), "res://data/dialogue/hearth.json")
	var hall := Interactable.new()
	hall.prompt = "Train in the Grey Cistern"
	hall.position = Vector3(0, ValleyShape.VILLAGE_HEIGHT, -18.6)
	hall.interacted.connect(func(_who: Player) -> void: travel("res://world/regions/grey_cistern.tscn", &"hall"))
	add_child(hall)

	# Testimonies that belong to things rather than people.
	var sluice := ValleyShape.ground(-13, -80)
	Props.box(self, Vector3(3.0, 1.8, 0.6), Color("8f958c"), sluice - Vector3.UP * 0.4, 0.5)
	Toon.part(self, Toon.cone(0.5, 0.5, 0.12), Props.BRONZE, sluice + Vector3(0.1, 1.5, 0.35), Vector3(90, 28, 0))
	_spot("Read the broken sluice", sluice + Vector3(0.6, 0, 1.1), "res://data/dialogue/sluice.json")
	var straw := ValleyShape.ground(-58, 9)
	Toon.part(self, Toon.cone(0.05, 0.05, 2.0), Props.TIMBER, straw + Vector3.UP)
	Toon.part(self, Toon.cone(0.42, 0.2, 1.0), Color("b5563c"), straw + Vector3.UP * 1.3)
	Toon.part(self, Toon.capsule(0.09, 1.7), Color("d9b25a"), straw + Vector3.UP * 1.55, Vector3(0, 0, 90))
	Toon.part(self, Toon.sphere(0.27), Color("e8c878"), straw + Vector3.UP * 2.05)
	Toon.part(self, Toon.cone(0.5, 0.05, 0.35), Color("8a6a3a"), straw + Vector3.UP * 2.3)
	_spot("Look at the scarecrow", straw, "res://data/dialogue/scarecrow.json")
	var bench := ValleyShape.ground(99, -8)
	Props.box(self, Vector3(2.2, 0.5, 0.6), Props.TIMBER, bench, 0.4)
	_spot("Sit on the bench", bench, "res://data/dialogue/bench.json")


## The river barge floats again once the canal runs.
func _build_dock() -> void:
	var at := ground(DOCK.x, DOCK.y)
	Props.box(self, Vector3(3.0, 0.3, 9.0), Props.TIMBER, Vector3(at.x, 1.35, at.z + 6.0))
	_barge = RiverBarge.new()
	_barge.position = Vector3(at.x, 1.0, at.z + 13.5)
	add_child(_barge)
	_barge_use = _use("Take the barge to Mossgrave", Vector3(at.x, 1.6, at.z + 9.0), func() -> void:
		travel(SCENES[&"mossgrave"], &"dock"))


## The world reads its own flags, so nothing else needs to tell it what changed.
func _refresh() -> void:
	gate.set_open(Quests.check("did:testimony:besa & done:dry"))
	_terrain.set_canal_running(GameState.has_flag(&"ondru_released"))
	var stuck := not GameState.has_flag(&"did:kite_taken")
	_kite.visible = stuck
	# The tune only finds its ending once the water is back.
	Music.set_layer(2, GameState.has_flag(&"ondru_released"))
	_kite_use.enabled = stuck
	_barge.visible = GameState.has_flag(&"ondru_released")
	_barge_use.enabled = _barge.visible


func _enter_gate() -> void:
	EventBus.happened.emit("enter_gate")
	# A finished dungeon starts afresh; an unfinished one resumes at its last Echo Bell.
	if GameState.has_flag(&"kite_cloak"):
		GameState.clear_flags("d01:")
		GameState.rings_back = 0
	travel(gate.destination, &"gate")


func _on_dialogue_action(action: String) -> void:
	if action == "gate:enter":
		_enter_gate()
		return
	if action == "closing":
		hud.show_title("Water in Tolli", "The first bell is quiet. Others are not.")
	else:
		super(action)


func _choose_return() -> void:
	GameState.entry = &"gate" if _flat_distance(ValleyShape.GATE) < 60.0 else &"village"
