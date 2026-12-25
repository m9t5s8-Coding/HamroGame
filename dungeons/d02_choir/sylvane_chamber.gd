class_name SylvaneChamber
extends Arena
## The apse, where Sylvane conducts three singers for something that died long ago.

const RADIUS := 15.5
const START_RANGE := 10.0

var sylvane: Sylvane
var singers: Array[RootSinger] = []
var gate: Stillgate
var started := false

var _use: Interactable


func _ready() -> void:
	arena_radius = 13.0
	listens = true
	ChoirDungeon.use_palette()
	_build_room()
	super()
	player.place_at(Vector3(0, 0.05, 9.5))
	camera_rig.yaw = 0.0
	sylvane = (preload("res://actors/bosses/sylvane.tscn").instantiate()) as Sylvane
	sylvane.position = Vector3(0, 0.05, -4)
	sylvane.level = GameState.level
	add_child(sylvane)
	var at: Array[Vector3] = [Vector3(-10.6, 0, -4.5), Vector3(0, 0, -13.2), Vector3(10.6, 0, -4.5)]
	for i in 3:
		var singer := RootSinger.new()
		singer.part = i
		singer.position = at[i]
		add_child(singer)
		singer.look_at(Vector3(0, 0, 2), Vector3.UP)
		singers.append(singer)
	sylvane.set_singers(singers)
	sylvane.released.connect(_on_released)
	sylvane.phase_changed.connect(func(phase: int) -> void: Music.set_layers(phase))
	gate = Stillgate.new()
	gate.open_prompt = "Go back to the forest"
	gate.position = Vector3(0, 0, 14.2)
	add_child(gate)
	gate.entered.connect(func() -> void: travel(Region.SCENES[&"mossgrave"], &"gate"))
	_use = Interactable.new()
	_use.prompt = "Take your place"
	_use.position = Vector3(0, 0, 5.2)
	_use.interacted.connect(func(_who: Player) -> void: begin())
	add_child(_use)
	Toon.part(self, Toon.cone(0.7, 0.6, 0.12), Color("c8d96f"), Vector3(0, 0.06, 5.2))
	Music.stop()
	hud.show_title("The Rootbound Choir", "The conductor")


func _physics_process(_delta: float) -> void:
	# After a defeat, walking up is enough.
	if not started and GameState.has_flag(&"d02:met") and player.global_position.distance_to(sylvane.global_position) < START_RANGE:
		begin()


func begin() -> void:
	if started:
		return
	started = true
	_use.enabled = false
	GameState.set_flag(&"d02:met")
	Music.play(&"sylvane", 1)
	sylvane.begin()
	hud.boss = sylvane
	hud.show_title("")


func _build_room() -> void:
	ChoirDungeon.light(self, Color("8a78c0"), 0.75)
	DungeonKit.floor_slab(self, -18, 18, -18, 18, 0.0)
	for i in 20:
		var angle := TAU * i / 20.0
		var wall := DungeonKit.block(self, Vector3(-2.6, -0.5, -0.5), Vector3(2.6, 11, 0.5))
		wall.position = Vector3(sin(angle) * RADIUS, 5.2, cos(angle) * RADIUS)
		wall.rotation.y = angle
		if i % 2 == 0:
			var rib := Vector3(sin(angle), 0, cos(angle)) * (RADIUS - 0.7)
			Toon.part(self, Toon.cone(0.6, 0.3, 11.0), RootWay.BARK, rib + Vector3.UP * 5.0)
			var bow := Toon.part(self, Toon.capsule(0.32, 11.0), RootWay.BARK, rib * 0.68 + Vector3.UP * 12.4)
			bow.basis = Basis(Quaternion(Vector3.UP, (-rib.normalized() + Vector3.UP * 0.75).normalized()))
	for i in 5:
		var angle := TAU * (i + 0.5) / 5.0
		DungeonKit.lantern(self, Vector3(sin(angle) * 11.0, 5.0, cos(angle) * 11.0), 10.0)


func _on_released() -> void:
	var first := not GameState.has_flag(&"sylvane_released")
	if first:
		GameState.set_flag(&"sylvane_released")
		GameState.add_item(&"last_baton")
		GameState.add_chimes(350)
	GameState.set_flag(&"d02:finished")
	EventBus.happened.emit("sylvane_released")
	GameState.add_dust(14)
	hud.boss = null
	Music.stop()
	if not GameState.has_flag(&"d02:fell"):
		GameState.set_flag(&"goal:d02_unbroken")
	SaveGame.save()
	player.hurtbox.invulnerable = true
	await get_tree().create_timer(1.6, false).timeout
	if not is_inside_tree():
		return
	hud.show_title("Recalled", "She kept it asleep. It had been dead for a hundred years.")
	await get_tree().create_timer(3.4, false).timeout
	if not is_inside_tree():
		return
	EventBus.dialogue_requested.emit(_results(first))
	gate.set_open(true)


func _results(first: bool) -> Dictionary:
	var gift := "\"There is one bar left,\" she says. You hum it together.\nYou have the Last Baton.\n" if first else ""
	return {"speaker": "The Rootbound Choir", "start": [{"go": "a"}], "nodes": {"a": {"text": gift + ChoirGoals.list(), "choices": [{"text": "Go back to the forest."}]}}}


func _after_defeat() -> void:
	GameState.set_flag(&"d02:fell")
	Music.set_ducked(false)
	get_tree().reload_current_scene()
