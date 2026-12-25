class_name ChoirDungeon
extends Arena
## The Rootbound Choir. A nave and a hub with three galleries, in any order: sleepers who
## wake to noise, flowers that want their phrases back, and an owl in the dark. When all
## three voices rest, the door to the apse opens. North is -Z. Progress is in "d02:" flags.

const CANTOR := preload("res://actors/enemies/bark_cantor.tscn")
const OWL := preload("res://actors/enemies/hush_owl.tscn")
const LOW_FLOOR := -3.0
const HIGH_FLOOR := 7.0
const PIT := -6.0
const VOICES: Array[StringName] = [&"d02:low", &"d02:middle", &"d02:high"]

var voices: Array[RootVoice] = []
var sleepers: Array[Mosswolf] = []
var flowers: PhraseFlowers
var encounters: Dictionary[String, Encounter] = {}
var bells: Array[EchoBell] = []
var apse_door: Portcullis
var gate: Stillgate

var _environment: Environment
var _woken := false
var _safe := Vector3.ZERO
var _safe_wait := 0.0


static func use_palette() -> void:
	DungeonKit.wall_colour = Color("5a4a5e")
	DungeonKit.floor_colour = Color("6f6450")


static func light(parent: Node3D, ambient: Color, energy: float) -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1c1530")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = energy
	environment.fog_enabled = true
	environment.fog_light_color = Color("3a2a52")
	environment.fog_density = 0.01
	var world := WorldEnvironment.new()
	world.environment = environment
	parent.add_child(world)
	var glow := DirectionalLight3D.new()
	glow.light_color = Color("e8d9a0")
	glow.light_energy = 0.6
	glow.rotation = Vector3(-1.1, 0.5, 0)
	glow.shadow_enabled = true
	glow.directional_shadow_max_distance = 60.0
	parent.add_child(glow)
	return environment


func _ready() -> void:
	arena_radius = 200.0
	listens = true
	use_palette()
	_environment = light(self, Color("8a78c0"), 0.7)
	_build_nave()
	_build_hub()
	_build_low()
	_build_middle()
	_build_high()
	_build_apse()
	super()
	_place_player()
	_place_sleepers()
	Music.play(&"choir", 1)
	_refresh()
	hud.show_title("The Rootbound Choir", "Three voices")


func ground_at(point: Vector3) -> Vector3:
	return Vector3(point.x, player.global_position.y, point.z)


func surface_at(_point: Vector3) -> StringName:
	return &"step_wood"


func _place_player() -> void:
	var at := Vector3(0, 0.05, 3.0)
	for bell in bells:
		if bell.is_awake():
			at = bell.global_position + Vector3(0, 0.05, 1.8)
	player.place_at(at)
	_safe = at
	camera_rig.yaw = 0.0
	camera_rig.global_position = player.global_position


func _physics_process(delta: float) -> void:
	# The owl's room is nearly dark.
	var at := player.global_position
	var in_dark := at.x > 30.0 and at.z < -38.0 and not voices[2].is_resting()
	_environment.ambient_light_energy = move_toward(_environment.ambient_light_energy, 0.22 if in_dark else 0.7, delta * 0.8)
	_safe_wait -= delta
	if at.y < -4.5 and player.state != Player.State.DEAD:
		Sfx.play(&"crack", at, 0.0)
		player.global_position = _safe + Vector3.UP * 0.1
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		if not player.god_mode:
			player.health.damage(minf(player.health.maximum * 0.08, player.health.current - 1.0))
		EventBus.notice.emit("The roots lift you back")
	elif _safe_wait <= 0.0 and player.is_on_floor():
		_safe_wait = 0.25
		_safe = at


func _refresh() -> void:
	var resting := 0
	for i in 3:
		var done := GameState.has_flag(VOICES[i])
		resting += int(done)
		Music.set_layer(i + 1, not done)
	apse_door.set_open(resting == 3)


# --- Building ---------------------------------------------------------------

func _door(at: Vector3, width: float, sideways := false) -> Portcullis:
	var door := Portcullis.new()
	door.width = width
	door.position = at
	door.rotation.y = PI * 0.5 if sideways else 0.0
	add_child(door)
	return door


func _encounter(id: String, at: Vector3, half: Vector2, waves: Array, exits: Array[Portcullis], entrances: Array[Portcullis]) -> void:
	var fight := Encounter.new()
	fight.flag = StringName("d02:" + id)
	fight.half_size = half
	fight.waves = waves
	fight.exits = exits
	fight.entrances = entrances
	fight.arena = self
	fight.position = at
	add_child(fight)
	encounters[id] = fight


func _echo_bell(index: int, at: Vector3) -> void:
	var bell := EchoBell.new()
	bell.flag = StringName("d02:echo_%d" % index)
	bell.arena = self
	bell.position = at
	add_child(bell)
	bells.append(bell)


func _voice(part: int, at: Vector3, yaw: float) -> void:
	var voice := RootVoice.new()
	voice.part = part
	voice.flag = VOICES[part]
	voice.player = player
	voice.position = at
	voice.rotation.y = yaw
	add_child(voice)
	voices.append(voice)
	voice.rested.connect(func() -> void:
		_refresh()
		SaveGame.save()
		if part == 0 and not _woken:
			GameState.set_flag(&"goal:d02_quiet")
			EventBus.notice.emit("Not one of them woke")
		elif VOICES.all(func(flag: StringName) -> bool: return GameState.has_flag(flag)):
			EventBus.notice.emit("A door opens in the hub"))


func _pollen(at: Vector3, radius: float) -> void:
	var drift := PollenDrift.new()
	drift.radius = radius
	drift.position = at
	add_child(drift)


func _chest(id: String, at: Vector3, yaw: float, items: Array[StringName], chimes: int, dust: int) -> void:
	var chest := Chest.new()
	chest.id = id
	chest.items = items
	chest.chimes = chimes
	chest.dust = dust
	chest.position = at
	chest.rotation.y = yaw
	add_child(chest)


## Ribs along a wall, so rooms look grown rather than built.
func _ribs(x: float, z0: float, z1: float, y: float, tall: float) -> void:
	var count := int((z1 - z0) / 4.0)
	for i in count + 1:
		Toon.part(self, Toon.cone(0.5, 0.26, tall), RootWay.BARK, Vector3(x, y + tall * 0.5, lerpf(z0, z1, float(i) / count)))


func _build_nave() -> void:
	DungeonKit.floor_slab(self, -5, 5, -14, 8, 0)
	DungeonKit.wall(self, true, 8.5, -6, 6, -1, 9)
	for side: float in [-5.5, 5.5]:
		DungeonKit.wall(self, false, side, -14, 9, -1, 9)
		_ribs(side * 0.88, -12, 6, 0, 9)
	DungeonKit.lantern(self, Vector3(-3.6, 3.6, -2))
	DungeonKit.lantern(self, Vector3(3.6, 3.6, -9))
	var exit := Stillgate.new()
	exit.open_prompt = "Leave the tree"
	exit.is_open = true
	exit.position = Vector3(0, 0, 7.0)
	add_child(exit)
	exit.entered.connect(func() -> void: travel(Region.SCENES[&"mossgrave"], &"gate"))
	# Pews that grew round the people in them.
	for i in 6:
		var side := -1.0 if i % 2 else 1.0
		Props.box(self, Vector3(2.0, 0.5, 0.7), RootWay.BARK, Vector3(3.4 * side, 0, 1.5 - (i / 2) * 4.2))
		Toon.part(self, Toon.cone(0.34, 0.2, 0.9), Color("8a7260"), Vector3(3.4 * side, 0.95, 1.5 - (i / 2) * 4.2))
	var spot := Interactable.new()
	spot.prompt = "Look at the pews"
	spot.position = Vector3(2.4, 0, 1.5)
	spot.interacted.connect(func(_who: Player) -> void: EventBus.dialogue_requested.emit("res://data/dialogue/pews.json"))
	add_child(spot)


func _build_hub() -> void:
	DungeonKit.floor_slab(self, -16, 16, -46, -14, 0)
	DungeonKit.wall(self, true, -14, -16, 16, -1, 13, [Vector3(0, 6, 0)])
	DungeonKit.wall(self, true, -46, -16, 16, -1, 13, [Vector3(0, 5, 0)])
	DungeonKit.wall(self, false, -16, -46, -14, -1, 13, [Vector3(-30, 5, 0)])
	# Two doors in the east wall: one on the floor, one up on the balcony.
	DungeonKit.wall(self, false, 16, -36, -14, -1, 13, [Vector3(-30, 5, 0)])
	DungeonKit.wall(self, false, 16, -46, -36, -1, 13, [Vector3(-43, 4, HIGH_FLOOR)])
	for side: float in [-15.2, 15.2]:
		_ribs(side, -38, -16, 0, 13)
	for corner: Vector3 in [Vector3(-13, 4, -17), Vector3(13, 4, -17), Vector3(-13, 4, -43), Vector3(3.4, 5, -44)]:
		DungeonKit.lantern(self, corner)
	# A pool of amber round a young tree, in the middle.
	Toon.part(self, Toon.cone(3.2, 3.2, 0.12), Color("d99a3c"), Vector3(0, 0.02, -29))
	Toon.part(self, Toon.cone(0.7, 0.4, 7.0), Color("e9e2d2"), Vector3(0, 3.5, -29))
	DungeonKit.block(self, Vector3(-0.6, 0, -29.6), Vector3(0.6, 6, -28.4), Color("e9e2d2"), 0.0)
	Toon.part(self, Toon.sphere(2.4), MossTerrain.LEAF_LIGHT, Vector3(0, 7.6, -29), Vector3.ZERO, Vector3(1.2, 0.6, 1.2))
	# Steps to climb for the upper gallery.
	for step: Array in [[4.6, 8.0, 2.4], [8.0, 12.0, 4.8], [12.0, 15.6, HIGH_FLOOR]]:
		DungeonKit.block(self, Vector3(step[0], 0, -45.5), Vector3(step[1], step[2], -40.5), RootWay.BARK, 0.0)
		Toon.part(self, Props.box_mesh(Vector3(step[1] - step[0], 0.1, 5.0)), RootWay.MOSS, Vector3((step[0] + step[1]) * 0.5, step[2], -43))
	_echo_bell(1, Vector3(-5.5, 0, -18.5))
	_encounter("hub", Vector3(0, 0, -30), Vector2(12, 11), [[[ENEMIES[3], Vector3(-6, 0, -5)], [ENEMIES[4], Vector3(6, 0, -6)], [ENEMIES[3], Vector3(7, 0, 3)]]], [], [])


## Low gallery: asleep, and best left so.
func _build_low() -> void:
	DungeonKit.ramp(self, Vector3(-16, 0, -30), Vector3(-28, LOW_FLOOR, -30), 6)
	for z: float in [-33.5, -26.5]:
		DungeonKit.wall(self, true, z, -28, -16, LOW_FLOOR - 1, 6)
	DungeonKit.floor_slab(self, -54, -28, -43, -17, LOW_FLOOR)
	DungeonKit.wall(self, false, -28, -43, -17, LOW_FLOOR - 1, 5, [Vector3(-30, 6, LOW_FLOOR)], 6.0)
	DungeonKit.wall(self, false, -54, -43, -17, LOW_FLOOR - 1, 5, [Vector3(-30, 5, LOW_FLOOR)])
	for z: float in [-43.0, -17.0]:
		DungeonKit.wall(self, true, z, -54, -28, LOW_FLOOR - 1, 5)
	for corner: Vector3 in [Vector3(-31, 0.8, -20), Vector3(-51, 0.8, -40), Vector3(-31, 0.8, -40), Vector3(-51, 0.8, -20)]:
		DungeonKit.lantern(self, corner, 9.0)
	for at: Vector3 in [Vector3(-34, LOW_FLOOR, -30), Vector3(-41, LOW_FLOOR, -26), Vector3(-47, LOW_FLOOR, -31)]:
		_pollen(at, 2.8)
	for pillar: Vector2 in [Vector2(-37, -37), Vector2(-37, -22.5), Vector2(-46, -37.5), Vector2(-46, -22.5)]:
		DungeonKit.block(self, Vector3(pillar.x - 0.9, LOW_FLOOR, pillar.y - 0.9), Vector3(pillar.x + 0.9, 5, pillar.y + 0.9), RootWay.BARK, 0.0)
	DungeonKit.floor_slab(self, -64, -54, -36, -24, LOW_FLOOR)
	DungeonKit.wall(self, false, -64.5, -36, -24, LOW_FLOOR - 1, 5)
	for z: float in [-36.5, -23.5]:
		DungeonKit.wall(self, true, z, -64, -54, LOW_FLOOR - 1, 5)
	_voice(0, Vector3(-62, LOW_FLOOR, -30), -PI * 0.5)
	_chest("d02_low", Vector3(-57, LOW_FLOOR, -34.8), PI, [], 90, 5)


func _place_sleepers() -> void:
	if GameState.has_flag(VOICES[0]):
		return
	for at: Vector3 in [Vector3(-36.5, LOW_FLOOR, -26), Vector3(-39.5, LOW_FLOOR, -33.5), Vector3(-44, LOW_FLOOR, -28.5), Vector3(-49, LOW_FLOOR, -26.5), Vector3(-50, LOW_FLOOR, -35)]:
		var wolf := (ENEMIES[3].instantiate()) as Mosswolf
		wolf.asleep = true
		wolf.level = GameState.level
		wolf.position = at + Vector3.UP * 0.1
		wolf.facing = at.x
		add_child(wolf)
		wolf.woke.connect(func() -> void: _woken = true)
		sleepers.append(wolf)


## Middle gallery: a gap, three flowers, and the Cantor behind them.
func _build_middle() -> void:
	DungeonKit.floor_slab(self, 16, 30, -36, -14, 0)
	DungeonKit.floor_slab(self, 44, 50, -36, -14, 0)
	DungeonKit.floor_slab(self, 30, 44, -36, -14, PIT)
	DungeonKit.block(self, Vector3(29.4, PIT, -36), Vector3(30, 0, -14), RootWay.BARK, 0.0)
	DungeonKit.block(self, Vector3(44, PIT, -36), Vector3(44.6, 0, -14), RootWay.BARK, 0.0)
	DungeonKit.wall(self, true, -36, 16, 50, PIT - 1, 6)
	DungeonKit.wall(self, true, -14, 16, 50, PIT - 1, 6, [Vector3(24, 3, 0)])
	for corner: Vector3 in [Vector3(18.5, 3.4, -34), Vector3(27, 3.4, -16), Vector3(47, 3.4, -34), Vector3(47, 3.4, -16)]:
		DungeonKit.lantern(self, corner, 10.0)
	flowers = PhraseFlowers.new()
	flowers.position = Vector3(26.5, 0, -25)
	flowers.bridge_from = Vector3(3.5, 0, 0)
	flowers.bridge_to = Vector3(17.5, 0, 0)
	add_child(flowers)

	# The rehearsal room, behind a wall that hums flat.
	var false_wall := BreakWall.new()
	false_wall.flag = &"d02:rehearsal"
	false_wall.player = player
	false_wall.position = Vector3(24, 0, -14)
	add_child(false_wall)
	DungeonKit.floor_slab(self, 19, 29, -14, -4, 0)
	DungeonKit.wall(self, true, -3.5, 19, 29, -1, 6)
	for x: float in [18.5, 29.5]:
		DungeonKit.wall(self, false, x, -14, -3, -1, 6)
	DungeonKit.lantern(self, Vector3(24, 3.2, -7), 9.0)
	for i in 5:
		Props.box(self, Vector3(0.8, 0.45, 0.6), RootWay.BARK, Vector3(20.6 + i * 1.7, 0, -9.0 + absf(i - 2) * 0.7))
	_chest("d02_rehearsal", Vector3(24, 0, -5.4), 0.0, [&"tuning_fork"], 60, 5)
	var note := Interactable.new()
	note.prompt = "Read the sheet music"
	note.position = Vector3(21.2, 0, -5.6)
	note.interacted.connect(func(_who: Player) -> void: EventBus.dialogue_requested.emit("res://data/dialogue/rehearsal.json"))
	add_child(note)
	false_wall.broken.connect(func() -> void: GameState.set_flag(&"goal:d02_rehearsal"))

	DungeonKit.wall(self, false, 50, -36, -14, -1, 7, [Vector3(-25, 5, 0)])
	DungeonKit.floor_slab(self, 50, 74, -37, -13, 0)
	for z: float in [-37.0, -13.0]:
		DungeonKit.wall(self, true, z, 50, 74, -1, 7)
	DungeonKit.wall(self, false, 74, -37, -13, -1, 7, [Vector3(-25, 5, 0)])
	for corner: Vector3 in [Vector3(52.5, 3.6, -34.5), Vector3(71.5, 3.6, -34.5), Vector3(52.5, 3.6, -15.5), Vector3(71.5, 3.6, -15.5)]:
		DungeonKit.lantern(self, corner)
	_encounter("cantor", Vector3(62, 0, -25), Vector2(10.5, 10.5), [
		[[CANTOR, Vector3(6, 0, 0)], [ENEMIES[3], Vector3(4, 0, -6)], [ENEMIES[3], Vector3(4, 0, 6)]],
	], [_door(Vector3(74, 0, -25), 5, true)], [_door(Vector3(50, 0, -25), 5, true)])
	DungeonKit.floor_slab(self, 74, 84, -31, -19, 0)
	DungeonKit.wall(self, false, 84.5, -31, -19, -1, 7)
	for z: float in [-31.5, -18.5]:
		DungeonKit.wall(self, true, z, 74, 84, -1, 7)
	_voice(1, Vector3(82, 0, -25), PI * 0.5)


## High gallery: in the dark with something that only hears.
func _build_high() -> void:
	DungeonKit.floor_slab(self, 15.6, 30, -46, -40, HIGH_FLOOR)
	for z: float in [-46.5, -39.5]:
		DungeonKit.wall(self, true, z, 16, 30, HIGH_FLOOR - 1, HIGH_FLOOR + 7)
	DungeonKit.lantern(self, Vector3(22, HIGH_FLOOR + 3.4, -45.4))
	DungeonKit.floor_slab(self, 30, 56, -62, -38, HIGH_FLOOR)
	DungeonKit.wall(self, false, 30, -62, -38, HIGH_FLOOR - 1, HIGH_FLOOR + 9, [Vector3(-43, 5, HIGH_FLOOR)])
	DungeonKit.wall(self, false, 56, -62, -38, HIGH_FLOOR - 1, HIGH_FLOOR + 9, [Vector3(-50, 5, HIGH_FLOOR)])
	for z: float in [-62.0, -38.0]:
		DungeonKit.wall(self, true, z, 30, 56, HIGH_FLOOR - 1, HIGH_FLOOR + 9)
	for pillar: Vector2 in [Vector2(37, -44.5), Vector2(49, -44.5), Vector2(37, -55.5), Vector2(49, -55.5)]:
		DungeonKit.block(self, Vector3(pillar.x - 0.8, HIGH_FLOOR, pillar.y - 0.8), Vector3(pillar.x + 0.8, HIGH_FLOOR + 3.2, pillar.y + 0.8), RootWay.BARK, 0.0)
	_encounter("owl", Vector3(43, HIGH_FLOOR, -50), Vector2(11.5, 10.5), [[[OWL, Vector3(0, 0, -2)]]],
			[_door(Vector3(56, HIGH_FLOOR, -50), 5, true)], [_door(Vector3(30, HIGH_FLOOR, -43), 5, true)])
	DungeonKit.floor_slab(self, 56, 66, -56, -44, HIGH_FLOOR)
	DungeonKit.wall(self, false, 66.5, -56, -44, HIGH_FLOOR - 1, HIGH_FLOOR + 7)
	for z: float in [-56.5, -43.5]:
		DungeonKit.wall(self, true, z, 56, 66, HIGH_FLOOR - 1, HIGH_FLOOR + 7)
	_voice(2, Vector3(64, HIGH_FLOOR, -50), PI * 0.5)
	_chest("d02_high", Vector3(58, HIGH_FLOOR, -45.2), 0.0, [], 100, 6)


func _build_apse() -> void:
	apse_door = _door(Vector3(0, 0, -46), 5)
	apse_door.set_open(VOICES.all(func(flag: StringName) -> bool: return GameState.has_flag(flag)), true)
	DungeonKit.floor_slab(self, -5, 5, -64, -46, 0)
	for side: float in [-5.5, 5.5]:
		DungeonKit.wall(self, false, side, -64, -46, -1, 9)
	DungeonKit.wall(self, true, -64.5, -6, 6, -1, 9)
	DungeonKit.lantern(self, Vector3(-3.6, 3.6, -52))
	DungeonKit.lantern(self, Vector3(3.6, 3.6, -58))
	_echo_bell(2, Vector3(-3.0, 0, -53))
	gate = Stillgate.new()
	gate.open_prompt = "Go to the conductor"
	gate.is_open = true
	gate.position = Vector3(0, 0, -62.5)
	add_child(gate)
	gate.entered.connect(func() -> void: travel("res://dungeons/d02_choir/sylvane_chamber.tscn"))


func _after_defeat() -> void:
	GameState.set_flag(&"d02:fell")
	get_tree().reload_current_scene()
