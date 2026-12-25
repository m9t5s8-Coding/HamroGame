class_name Mossgrave
extends Region
## The forest that listens: Kaathu, the ruin that matches it, the root roads and the Choir Tree.

const DUNGEON := "res://dungeons/d02_choir/choir_dungeon.tscn"
const ENTRIES: Dictionary[StringName, Vector3] = {
	&"village": Vector3(3.5, 0.0, 74), &"dock": Vector3(0, 0.0, 109), &"gate": Vector3(0, PI, -41),
}
const CAMPS: Array[Array] = [
	["root_road", 0, 14, [3, 3]], ["spore_hollow", 72, 12, [4, 3, 3]], ["bark_grove", 84, -58, [5, 4]],
	["vine_glade", -72, 62, [6, 3]], ["moss_slope", -72, -62, [3, 5, 3]],
]
const STONES: Array[Array] = [["moss_east", 118, -14, [1, 2, 0, 1]], ["moss_west", -116, 58, [2, 0, 0, 1]], ["moss_north", 44, -104, [0, 1, 2, 1, 0]]]

var kaathu: Kaathu
var moolu: Moolu

var _terrain: MossTerrain
var _paintings: Array[Node3D] = []


func _ready() -> void:
	id = &"mossgrave"
	GameState.region = id
	entries = ENTRIES
	town = Kaathu.town()
	arena_radius = 150.0
	listens = true
	sky.haze = Color("8fb8a4")
	sky.haze_amount = 0.75
	sky.haze_density = 0.0065
	_terrain = MossTerrain.new()
	add_child(_terrain)
	kaathu = Kaathu.new()
	add_child(kaathu)
	super()
	_place_player()
	_open_trade()
	_build_people("res://data/npcs_kaathu.json")
	_build_places()
	_build_tree()
	_build_ruin()
	_build_roots()
	GameState.changed.connect(_refresh)
	Quests.updated.connect(_refresh)
	EventBus.dialogue_action.connect(_on_dialogue_action)
	Music.play(&"mossgrave", 2)
	_refresh()
	hud.show_title("Mossgrave", "The forest that listens")
	hud.lesson = Tutorial.new()
	hud.lesson.arena = self
	add_child(hud.lesson)
	if not GameState.has_flag(&"root_grip"):
		GameState.set_flag(&"root_grip")
		GameState.add_dust(6)
	if not Quests.active.has("listening") and not Quests.is_done("listening"):
		Quests.start("listening")


func ground(x: float, z: float) -> Vector3:
	return MossShape.ground(x, z)


func way_out() -> Vector3:
	return ground(MossShape.DOCK.x, MossShape.DOCK.y)


func surface_at(point: Vector3) -> StringName:
	if point.y > MossShape.height(point.x, point.z) + 0.6:
		return &"step_wood"
	return &"step_dirt" if MossShape.path_distance(point.x, point.z) < 1.8 else &"step_grass"


## The gate stands on the root bridge, high above the ground.
func _place_player() -> void:
	super()
	if GameState.entry == &"gate":
		player.place_at(Vector3(player.global_position.x, MossShape.RIM + 0.1, player.global_position.z), PI)
		camera_rig.global_position = player.global_position


func _build_places() -> void:
	for data in CAMPS:
		_add_camp(data)
	for data in STONES:
		_add_stone(data)
	var dock := ground(MossShape.DOCK.x, MossShape.DOCK.y)
	Props.box(self, Vector3(3.0, 0.3, 9.0), Props.TIMBER, Vector3(0, 1.35, 116))
	var barge := RiverBarge.new()
	barge.position = Vector3(0, 1.0, 123.5)
	add_child(barge)
	_use("Take the barge to Dhunvale", Vector3(dock.x, 1.6, 119), func() -> void: travel(SCENES[&"dhunvale"], &"dock"))
	_counter("Trade with Nettle", Vector3(13.6, MossShape.VILLAGE_HEIGHT, 68.9), TradeScreen.Mode.SHOP)
	var bench := Vector3(-13.4, MossShape.VILLAGE_HEIGHT, 56.6)
	Props.box(self, Vector3(1.0, 0.9, 2.2), Color("6a5340"), bench)
	Toon.part(self, Toon.cone(0.2, 0.09, 0.3), Props.BRONZE, bench + Vector3(0, 1.06, 0.4))
	_counter("Work at the bench", bench, TradeScreen.Mode.BENCH)
	_spot("Rest by the fire", ground(0, 62), "res://data/dialogue/kaathu_fire.json")
	_spot("Look at the old tree", ground(-12.8, 71.6), "res://data/dialogue/boundary_tree.json")

	# Things only fire opens.
	for data: Array in [["hollow", Vector3(60, 0, 71.6), 0.0, 6.0], ["north", Vector3(44, 0, -97.4), 0.0, 6.5]]:
		var thorns := Bramble.new()
		thorns.id = "moss_" + data[0]
		thorns.size = Vector3(data[3], 3.6, 1.3)
		thorns.position = ground(data[1].x, data[1].z)
		thorns.rotation.y = data[2]
		add_child(thorns)
	_build_hollow()

	moolu = Moolu.new()
	moolu.player = player
	moolu.position = ground(-30, 40)
	moolu.trail = [Vector2(-40, 38), Vector2(-52, 30), Vector2(-60, 22), Vector2(-58, 32), Vector2(-50, 44)]
	add_child(moolu)
	moolu.arrived.connect(func() -> void:
		if GameState.has_flag(&"moolu"):
			return
		GameState.set_flag(&"moolu")
		EventBus.notice.emit("The Moolu found its supper, and shares")
		for i in 2:
			GameState.add_item(&"dye_moss")
		GameState.add_item(&"moolu_bell"))


## A fallen trunk used as a library, closed by thorns.
func _build_hollow() -> void:
	var at := ground(60, 78)
	for side: float in [-3.4, 3.4]:
		DungeonKit.block(self, at + Vector3(side - 0.5, -1, -5), at + Vector3(side + 0.5, 4.2, 6), RootWay.BARK, 0.0)
	DungeonKit.block(self, at + Vector3(-3.9, 3.8, -5), at + Vector3(3.9, 4.8, 6), RootWay.BARK, 0.0)
	DungeonKit.block(self, at + Vector3(-3.9, -1, 5.5), at + Vector3(3.9, 4.2, 6.5), RootWay.BARK, 0.0)
	Toon.part(self, Toon.capsule(4.4, 15.0), RootWay.BARK, at + Vector3(0, 5.0, 0.6), Vector3(90, 0, 0), Vector3(1.05, 1, 0.42))
	for i in 5:
		for row in 2:
			Toon.part(self, Props.box_mesh(Vector3(0.35, 0.5, 0.7)), Kaathu.CLOTHS[(i + row) % 4], at + Vector3(-2.6, 0.9 + row * 1.1, -2.6 + i * 1.4))
	DungeonKit.lantern(self, at + Vector3(0, 2.7, 2.0), 8.0)
	_add_chest("moss_hollow", at + Vector3(1.4, 0, 3.6), 0.0, [&"whisper_reed"], 60, 4)
	_spot("Read the open book", at + Vector3(-1.6, 0, 3.4), "res://data/dialogue/hollow_book.json")


## White, leafless, and older than the forest round it.
func _build_tree() -> void:
	var foot := Vector3(MossShape.SINK.x, MossShape.SINK_FLOOR, MossShape.SINK.y)
	var pale := Color("e9e2d2")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = 7.6
	form.height = 60.0
	shape.shape = form
	shape.position.y = 28.0
	body.add_child(shape)
	body.position = foot
	add_child(body)
	Toon.part(body, Toon.cone(9.5, 7.4, 16.0), pale, Vector3(0, 7.0, 0))
	Toon.part(body, Toon.cone(7.4, 4.6, 34.0), pale, Vector3(0, 32.0, 0))
	for i in 9:
		var angle := TAU * i / 9.0
		var out := Vector3(cos(angle), 0, sin(angle))
		Toon.part(body, Toon.capsule(1.5, 14.0), pale.darkened(0.08), out * 9.5 + Vector3.UP * 1.0, Vector3(rad_to_deg(sin(angle)) * 1.05, 0, -rad_to_deg(cos(angle)) * 1.05))
		var branch := Toon.part(body, Toon.cone(1.1, 0.12, 21.0), pale, out * 9.0 + Vector3.UP * (47.0 + 3.0 * (i % 3)))
		branch.basis = Basis(Quaternion(Vector3.UP, (out + Vector3.UP * 0.75).normalized()))
	_add_chest("moss_sink", foot + Vector3(17.5, 0.1, 6), -PI * 0.5, [&"amberwood"], 60, 4)
	# The way across: a root from the rim to the door in the trunk.
	var bridge := RootWay.new()
	bridge.width = 3.4
	bridge.points = [Vector3(0, 10, -17), Vector3(1.2, 10.6, -26), Vector3(0.6, 10.6, -35), Vector3(0, 10, -42)]
	add_child(bridge)
	DungeonKit.block(self, Vector3(-6, 8.8, -51), Vector3(6, 10.0, -39), RootWay.BARK, 0.0)
	gate = Stillgate.new()
	gate.destination = DUNGEON
	gate.open_prompt = "Go in and listen"
	gate.position = Vector3(MossShape.GATE.x, 10.0, MossShape.GATE.y - 2.0)
	add_child(gate)
	gate.entered.connect(func() -> void: EventBus.dialogue_requested.emit(ChoirGoals.panel()))


## The same five houses on the same plan, long empty.
func _build_ruin() -> void:
	var middle := ground(MossShape.RUIN.x, MossShape.RUIN.y)
	var stone := Color("8a8494")
	for i in Kaathu.HOUSES.size():
		var plan := Kaathu.HOUSES[i]
		var at := middle + Vector3(plan.x, 0, plan.y)
		for k in 14:
			var angle := TAU * k / 14.0
			# The doorway faces the middle, as it does in Kaathu.
			if absf(angle_difference(angle, atan2(-plan.x, -plan.y))) < 0.4:
				continue
			var tall := 0.7 + 1.6 * fposmod(k * 0.618 + i * 0.31, 1.0)
			Props.box(self, Vector3(plan.z * 0.42, tall, 0.5), stone, at + Vector3(sin(angle), 0, cos(angle)) * plan.z, angle)
	for k in 9:
		var angle := TAU * k / 9.0
		Toon.part(self, Toon.sphere(0.3), stone.darkened(0.2), middle + Vector3(cos(angle), 0.1, sin(angle)) * 1.1, Vector3.ZERO, Vector3(1, 0.7, 1))
	_spot("Look at the cold hearth", middle, "res://data/dialogue/ruin.json")
	_add_chest("moss_ruin", middle + Vector3(0, 0, -22), 0.0, [&"bark_coat"], 50, 4)
	# Three old paintings, each with one colour gone.
	for data: Array in [["ruin", middle + Vector3(-18.2, 0, 7.6), 1.9], ["road", ground(40, 31.5), 0.3], ["rim", ground(-7.4, -10.5), 0.9]]:
		var board := Node3D.new()
		board.position = data[1]
		board.rotation.y = data[2]
		add_child(board)
		Props.box(board, Vector3(2.0, 1.6, 0.15), Color("6a5340"), Vector3(0, 0.7, 0))
		Toon.part(board, Props.box_mesh(Vector3(1.8, 1.4, 0.05)), Color("e6dcc2"), Vector3(0, 1.5, 0.08))
		for k in 5:
			Toon.part(board, Toon.sphere(0.2), Color("c9c4bc") if k == 2 else Kaathu.CLOTHS[k % 4], Vector3(-0.65 + k * 0.32, 1.45 + 0.2 * sin(k * 2.0), 0.1), Vector3.ZERO, Vector3(1, 1, 0.2))
		_spot("Look at the old painting", data[1], "res://data/dialogue/painting_%s.json" % data[0])
		_paintings.append(board)


## The high road: climb the stumps, then follow the root to the lookout.
func _build_roots() -> void:
	var start := ground(30, 40)
	for i in 3:
		var tall := 2.6 + i * 2.6
		DungeonKit.block(self, start + Vector3(i * 3.4 - 1.7, -2, -1.8), start + Vector3(i * 3.4 + 1.7, tall, 1.8), RootWay.BARK, 0.0)
		Toon.part(self, Props.box_mesh(Vector3(3.5, 0.12, 3.7)), RootWay.MOSS, start + Vector3(i * 3.4, tall, 0))
	var high := start.y + 7.8
	var way := RootWay.new()
	way.points = [Vector3(start.x + 8.0, high, 40), Vector3(50, high + 0.6, 44), Vector3(64, high + 1.8, 46), Vector3(80, high + 1.8, 40), Vector3(92, high + 2.6, 30)]
	add_child(way)
	DungeonKit.block(self, Vector3(89, high - 14, 25), Vector3(97, high + 2.6, 33), RootWay.BARK, 0.0)
	_add_chest("moss_high", Vector3(94.6, high + 2.6, 28), 0.9, [&"moth_sleeves"], 70, 5)


func _refresh() -> void:
	gate.set_open(Quests.check("did:ulle_ruin & done:listening") or GameState.has_flag(&"did:enter_choir"))
	kaathu.show_lost_colour(Quests.is_done("colour"))
	# The top voice of the music stops near the tree, and for good once the choir rests.
	Music.set_layer(2, GameState.has_flag(&"sylvane_released"))


func _physics_process(_delta: float) -> void:
	var from_tree := _flat_distance(MossShape.SINK)
	if not GameState.has_flag(&"sylvane_released"):
		Music.set_layer(1, from_tree > 62.0)


func _on_dialogue_action(action: String) -> void:
	if action == "gate:choir":
		EventBus.happened.emit("enter_choir")
		if GameState.has_flag(&"d02:finished"):
			GameState.clear_flags("d02:")
		travel(DUNGEON, &"gate")
	elif action == "learn:ember":
		if not GameState.has_flag(&"tone:ember"):
			GameState.set_flag(&"tone:ember")
			player.tone = Tone.Type.EMBER
			Sfx.play(&"fire", player.global_position, 4.0)
			EventBus.notice.emit("You can sing Ember")
	elif action == "closing_moss":
		hud.show_title("The choir is quiet", "Three voices, and one bar left over.")
	else:
		super(action)


func _choose_return() -> void:
	GameState.entry = &"gate" if _flat_distance(MossShape.SINK) < 45.0 else &"village"
