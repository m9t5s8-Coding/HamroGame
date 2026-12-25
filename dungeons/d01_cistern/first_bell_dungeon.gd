class_name FirstBellDungeon
extends Arena
## Cistern of the First Bell. A stair down, a hall where a bell moves the water, a guarded
## room, a gallery of currents, three pools, the Warden, the Twins, and Ondru's door.
## North is -Z. Everything the player has done is kept in "d01:" flags.

const WARDEN := preload("res://actors/enemies/verdigris_warden.tscn")
const RILL := preload("res://actors/enemies/twin_rill.tscn")
const SILT := preload("res://actors/enemies/twin_silt.tscn")

const TOP := 16.0
const HALL := 12.0
const HALL_BOTTOM := 6.0
const MIDDLE := 8.0
const PIT_BOTTOM := 3.0
const DEEP := 4.0
const SWEPT_DEPTH := 1.15

const PITS: Array[float] = [37.0, 44.0, 51.0]
const PIT_Z := -55.0
const NICHE_LEVEL := 3

var hall_water: Basin
var hall_raft: Raft
var pit_water: Array[Basin] = []
var twin_water: Basin
var statue_at := 0
var statue: Node3D
var encounters: Dictionary[String, Encounter] = {}
var bells: Array[EchoBell] = []
var surge: Surge
var gate: Stillgate

var _puzzle_door: Portcullis
var _safe := Vector3.ZERO
var _safe_wait := 0.0


func _ready() -> void:
	arena_radius = 200.0
	DungeonKit.wall_colour = DungeonKit.WALL
	DungeonKit.floor_colour = DungeonKit.FLOOR
	_build_light()
	_build_stair()
	_build_hall()
	_build_guard_room()
	_build_gallery()
	_build_puzzle()
	_build_warden_room()
	_build_twin_room()
	super()
	_place_player()
	EventBus.dialogue_action.connect(_on_dialogue_action)
	hud.show_title("Cistern of the First Bell", "One toll")
	_place_chest("d01_school", Vector3(-22.0, HALL_BOTTOM, -38.6), 0.6, [&"borrowed_ember"], 40, 3)
	_place_chest("d01_pools", Vector3(33.0, MIDDLE, -47.2), 0.9, [], 80, 6)
	Music.play(&"cistern", 1)


func ground_at(point: Vector3) -> Vector3:
	return Vector3(point.x, player.global_position.y, point.z)


## The furthest Echo Bell reached, or the entrance.
func _place_player() -> void:
	var at := Vector3(0, TOP + 0.05, 1.0)
	var yaw := 0.0
	for bell in bells:
		if bell.is_awake():
			at = bell.global_position + Vector3(0, 0.05, 1.6)
			yaw = bell.get_meta(&"yaw")
	player.place_at(at, yaw)
	_safe = at
	camera_rig.yaw = yaw
	camera_rig.global_position = player.global_position


func _place_chest(id: String, at: Vector3, yaw: float, items: Array[StringName], chimes: int, dust: int) -> void:
	var chest := Chest.new()
	chest.id = id
	chest.items = items
	chest.chimes = chimes
	chest.dust = dust
	chest.position = at
	chest.rotation.y = yaw
	add_child(chest)


func _physics_process(delta: float) -> void:
	# Each Echo Bell adds an instrument.
	Music.set_layers(1 + bells.filter(func(bell: EchoBell) -> bool: return bell.is_awake()).size())
	_keep_dry(delta)
	_float_statue(delta)


## Deep water, or the bottom of a puzzle pit, carries the player back to firm ground.
func _keep_dry(delta: float) -> void:
	if player.state == Player.State.DEAD:
		return
	var at := player.global_position
	var pool := WaterPool.at(at)
	var depth := pool.global_position.y + pool.depth - at.y if pool else 0.0
	var in_pit := absf(at.z - PIT_Z) < 3.0 and at.x > 34.0 and at.x < 54.0 and at.y < MIDDLE - 1.6 and at.y > PIT_BOTTOM - 1.0
	if depth > SWEPT_DEPTH or in_pit or at.y < PIT_BOTTOM - 4.0:
		Sfx.play(&"splash", at, 2.0)
		Burst.spawn(self, at + Vector3.UP, Color("bfeaff"), 24, 6.0, 0.1)
		player.global_position = _safe + Vector3.UP * 0.1
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		if not player.god_mode:
			player.health.damage(minf(player.health.maximum * 0.08, player.health.current - 1.0))
		EventBus.notice.emit("The water carries you back")
		return
	_safe_wait -= delta
	var on_raft := player.get_platform_velocity() != Vector3.ZERO or _is_on_raft(at)
	if _safe_wait <= 0.0 and player.is_on_floor() and depth < 0.5 and not on_raft and not _is_in_hall_basin(at):
		_safe_wait = 0.25
		_safe = at


func _is_on_raft(at: Vector3) -> bool:
	return absf(at.x - hall_raft.global_position.x) < 3.3 and absf(at.z - hall_raft.global_position.z) < 5.3


func _is_in_hall_basin(at: Vector3) -> bool:
	return absf(at.x) < 13.0 and at.z < -26.8 and at.z > -43.2


# --- Building ---------------------------------------------------------------

func _build_light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("0c1c2a")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("5f86b0")
	environment.ambient_light_energy = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color("14303f")
	environment.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var glow := DirectionalLight3D.new()
	glow.light_color = Color("a9dcf0")
	glow.light_energy = 0.55
	glow.rotation = Vector3(-1.1, 0.5, 0)
	glow.shadow_enabled = true
	glow.directional_shadow_max_distance = 60.0
	add_child(glow)


func _door(at: Vector3, width: float, sideways := false) -> Portcullis:
	var door := Portcullis.new()
	door.width = width
	door.position = at
	door.rotation.y = PI * 0.5 if sideways else 0.0
	add_child(door)
	return door


func _bell(at: Vector3, yaw: float, pitch: float, settle: float) -> WallBell:
	var bell := WallBell.new()
	bell.position = at
	bell.rotation.y = yaw
	bell.pitch = pitch
	bell.settle_time = settle
	add_child(bell)
	return bell


func _echo_bell(index: int, at: Vector3, yaw: float) -> void:
	var bell := EchoBell.new()
	bell.flag = StringName("d01:echo_%d" % index)
	bell.arena = self
	bell.position = at
	bell.set_meta(&"yaw", yaw)
	add_child(bell)
	bells.append(bell)


func _encounter(id: String, at: Vector3, half: Vector2, waves: Array, exits: Array[Portcullis], entrances: Array[Portcullis]) -> Encounter:
	var fight := Encounter.new()
	fight.flag = StringName("d01:" + id)
	fight.half_size = half
	fight.waves = waves
	fight.exits = exits
	fight.entrances = entrances
	fight.arena = self
	fight.position = at
	add_child(fight)
	encounters[id] = fight
	return fight


func _build_stair() -> void:
	DungeonKit.floor_slab(self, -4, 4, -2, 6, TOP)
	DungeonKit.ramp(self, Vector3(0, TOP, -2), Vector3(0, HALL, -14), 8)
	DungeonKit.floor_slab(self, -4, 4, -20, -14, HALL)
	for side: float in [-4.5, 4.5]:
		DungeonKit.wall(self, false, side, -20, 6, HALL - 1, TOP + 6)
	DungeonKit.wall(self, true, 6.5, -5, 5, TOP - 1, TOP + 6)
	DungeonKit.lantern(self, Vector3(-3.2, TOP + 3.2, -1))
	DungeonKit.lantern(self, Vector3(3.2, HALL + 3.4, -16))
	var exit := Stillgate.new()
	exit.open_prompt = "Leave the cistern"
	exit.is_open = true
	exit.position = Vector3(0, TOP, 5.0)
	add_child(exit)
	exit.entered.connect(func() -> void: travel("res://world/regions/dhunvale/dhunvale.tscn", &"gate"))
	for i in 17:
		Toon.part(self, Props.box_mesh(Vector3(0.04, 0.34, 0.05)), Color("cfe0dc"), Vector3(-3.97, TOP + 0.75, 0.6 - i * 0.11 - (i / 5) * 0.12), Vector3(0 if i % 5 != 4 else 50, 0, 0))
	_spot("Look at the marks", Vector3(-3.4, TOP, -0.4), "res://data/dialogue/tally.json")


func _spot(prompt: String, at: Vector3, dialogue: String) -> void:
	var spot := Interactable.new()
	spot.prompt = prompt
	spot.position = at
	spot.interacted.connect(func(_who: Player) -> void: EventBus.dialogue_requested.emit(dialogue))
	add_child(spot)


func _build_hall() -> void:
	DungeonKit.floor_slab(self, -13, 13, -27, -20, HALL)
	DungeonKit.floor_slab(self, -13, 13, -50, -43, HALL)
	DungeonKit.floor_slab(self, -13, 13, -43, -27, HALL_BOTTOM)
	DungeonKit.block(self, Vector3(-13, HALL_BOTTOM - 1, -27), Vector3(13, HALL - 1, -26))
	DungeonKit.block(self, Vector3(-13, HALL_BOTTOM - 1, -44), Vector3(13, HALL - 1, -43))
	# The way back up from the bottom.
	DungeonKit.ramp(self, Vector3(11.5, HALL, -27), Vector3(11.5, HALL_BOTTOM, -42), 3)
	DungeonKit.wall(self, true, -20, -13, 13, HALL - 1, HALL + 8, [Vector3(0, 8, HALL)])
	DungeonKit.wall(self, true, -50, -13, 13, HALL - 1, HALL + 8, [Vector3(0, 5, HALL)])
	DungeonKit.wall(self, false, 13.5, -50, -20, HALL_BOTTOM - 1, HALL + 8)
	DungeonKit.wall(self, false, -13.5, -50, -20, HALL_BOTTOM - 1, HALL + 8, [Vector3(-35, 3.4, HALL_BOTTOM)], 3.2)
	for corner: Vector3 in [Vector3(-11, HALL + 3.6, -22), Vector3(11, HALL + 3.6, -22), Vector3(-11, HALL + 3.6, -48), Vector3(11, HALL + 3.6, -48)]:
		DungeonKit.lantern(self, corner)

	hall_water = Basin.new()
	hall_water.position = Vector3(0, 0, -35)
	hall_water.size = Vector2(26, 16)
	hall_water.bottom = HALL_BOTTOM
	hall_water.levels = [HALL_BOTTOM + 0.15, HALL - 0.45]
	hall_water.level = 1 if GameState.has_flag(&"d01:hall_high") else 0
	add_child(hall_water)
	hall_raft = Raft.new()
	hall_raft.basin = hall_water
	hall_raft.position = Vector3(0, 0, -35)
	add_child(hall_raft)
	for bell: WallBell in [_bell(Vector3(-7, HALL, -22.6), PI, 1.0, 4.5), _bell(Vector3(7, HALL, -47.4), 0.0, 1.0, 4.5)]:
		bell.rung.connect(func(_who: WallBell) -> void:
			hall_water.set_level(1 - hall_water.level)
			if hall_water.level == 1:
				GameState.set_flag(&"d01:hall_high")
			else:
				GameState.flags.erase(&"d01:hall_high")
			EventBus.happened.emit("d01:hall_bell"))

	# The drowned schoolroom, reachable only while the water is low.
	DungeonKit.floor_slab(self, -23, -13, -40, -30, HALL_BOTTOM)
	DungeonKit.wall(self, true, -30, -23, -13, HALL_BOTTOM - 1, HALL)
	DungeonKit.wall(self, true, -40, -23, -13, HALL_BOTTOM - 1, HALL)
	DungeonKit.wall(self, false, -23.5, -40, -30, HALL_BOTTOM - 1, HALL)
	DungeonKit.lantern(self, Vector3(-18, HALL_BOTTOM + 3.2, -35), 9.0)
	for i in 6:
		var desk := Vector3(-20.5 + (i % 3) * 2.2, HALL_BOTTOM, -38.8 + (i / 3) * 1.9)
		Props.box(self, Vector3(1.1, 0.6, 0.6), Props.TIMBER, desk)
		Toon.part(self, Props.box_mesh(Vector3(0.4, 0.04, 0.3)), Color("2c3a40"), desk + Vector3(0, 0.63, 0))
	for i in 4:
		Toon.part(self, Props.box_mesh(Vector3(0.25, 2.4, 0.12)), Props.TIMBER, Vector3(-13.9, HALL_BOTTOM + 1.2, -33.0 + i * 0.32 - 0.6), Vector3(0, 90, 12 * (i - 1.5)))
	_spot("Read the slate", Vector3(-21.8, HALL_BOTTOM, -32.2), "res://data/dialogue/schoolroom.json")
	Props.box(self, Vector3(2.0, 1.4, 0.12), Color("2c3a40"), Vector3(-21.8, HALL_BOTTOM + 0.9, -30.7), 0.0, false)


func _build_guard_room() -> void:
	DungeonKit.floor_slab(self, -4, 4, -56, -50, HALL)
	DungeonKit.floor_slab(self, -9, 9, -74, -56, HALL)
	DungeonKit.floor_slab(self, -4, 4, -90, -74, HALL)
	for side: float in [-4.5, 4.5]:
		DungeonKit.wall(self, false, side, -56, -50, HALL - 1, HALL + 7)
	DungeonKit.wall(self, false, -4.5, -91, -74, HALL - 1, HALL + 7)
	DungeonKit.wall(self, false, 4.5, -82, -74, HALL - 1, HALL + 7)
	for z: float in [-56.0, -74.0]:
		DungeonKit.wall(self, true, z, -9, 9, HALL - 1, HALL + 7, [Vector3(0, 5, HALL)])
	for side: float in [-9.5, 9.5]:
		DungeonKit.wall(self, false, side, -74, -56, HALL - 1, HALL + 7)
	DungeonKit.lantern(self, Vector3(-7.4, HALL + 3.4, -65))
	DungeonKit.lantern(self, Vector3(7.4, HALL + 3.4, -65))
	DungeonKit.lantern(self, Vector3(-3.2, HALL + 3.4, -80))
	_encounter("guard", Vector3(0, HALL, -65), Vector2(8, 7.5), [
		[[ENEMIES[0], Vector3(-3, 0, -4)], [ENEMIES[0], Vector3(3, 0, -4)]],
		[[ENEMIES[1], Vector3(0, 0, -4)], [ENEMIES[0], Vector3(-4, 0, -6)], [ENEMIES[0], Vector3(4, 0, -6)]],
	], [_door(Vector3(0, HALL, -74), 5)], [])
	_echo_bell(1, Vector3(-2.4, HALL, -78.5), 0.0)


func _build_gallery() -> void:
	DungeonKit.floor_slab(self, 4, 48, -90, -82, HALL)
	DungeonKit.wall(self, true, -90.5, -5, 48, HALL - 1, HALL + 7)
	DungeonKit.wall(self, true, -81.5, 4, 40, HALL - 1, HALL + 7)
	DungeonKit.wall(self, false, 48.5, -91, -69, MIDDLE - 1, HALL + 7)
	DungeonKit.wall(self, false, 39.5, -82, -69, MIDDLE - 1, HALL + 7)
	for pillar: Vector2 in [Vector2(12, -83.6), Vector2(19, -88.4), Vector2(26, -83.6), Vector2(33, -88.4)]:
		DungeonKit.block(self, Vector3(pillar.x - 0.7, HALL, pillar.y - 1.6), Vector3(pillar.x + 0.7, HALL + 7, pillar.y + 1.6), DungeonKit.TRIM)
	for x: float in [8.0, 22.0, 36.0]:
		DungeonKit.lantern(self, Vector3(x, HALL + 4.0, -89.4))
	surge = Surge.new()
	surge.player = player
	surge.length = 35.0
	surge.position = Vector3(21.5, HALL, -86)
	add_child(surge)
	DungeonKit.ramp(self, Vector3(44, HALL, -82), Vector3(44, MIDDLE, -69), 8)


func _build_puzzle() -> void:
	DungeonKit.floor_slab(self, 31, 57, -69, PIT_Z - 2.5, MIDDLE)
	DungeonKit.floor_slab(self, 31, 57, PIT_Z + 2.5, -45, MIDDLE)
	var edges: Array[Vector2] = [Vector2(31, 34.5), Vector2(39.5, 41.5), Vector2(46.5, 48.5), Vector2(53.5, 57)]
	for edge in edges:
		DungeonKit.block(self, Vector3(edge.x, PIT_BOTTOM - 1, PIT_Z - 2.5), Vector3(edge.y, MIDDLE, PIT_Z + 2.5), DungeonKit.FLOOR, 0.5)
	DungeonKit.floor_slab(self, 34, 54, PIT_Z - 3, PIT_Z + 3, PIT_BOTTOM)
	for z: float in [PIT_Z - 2.5, PIT_Z + 1.5]:
		DungeonKit.block(self, Vector3(34, PIT_BOTTOM - 1, z), Vector3(54, MIDDLE - 1, z + 1.0) if z > PIT_Z else Vector3(54, MIDDLE - 1, z - 0.5))
	DungeonKit.wall(self, true, -69, 31, 57, MIDDLE - 1, MIDDLE + 9, [Vector3(44, 8, MIDDLE)])
	DungeonKit.wall(self, true, -45, 31, 57, MIDDLE - 1, MIDDLE + 9, [Vector3(44, 5, MIDDLE)])
	DungeonKit.wall(self, false, 30.5, -69, -45, MIDDLE - 1, MIDDLE + 9)
	DungeonKit.wall(self, false, 57.5, -69, -45, MIDDLE - 1, MIDDLE + 9)
	for at: Vector3 in [Vector3(32.6, MIDDLE + 3.6, -66), Vector3(55.4, MIDDLE + 3.6, -66), Vector3(32.6, MIDDLE + 3.6, -48), Vector3(55.4, MIDDLE + 3.6, -48)]:
		DungeonKit.lantern(self, at)
	_puzzle_door = _door(Vector3(44, MIDDLE, -45), 5)
	var solved := GameState.has_flag(&"d01:puzzle")
	_puzzle_door.set_open(solved, true)
	var start: Array[int] = [0, 2, 1]
	for i in 3:
		var water := Basin.new()
		water.position = Vector3(PITS[i], 0, PIT_Z)
		water.size = Vector2(5, 5)
		water.bottom = PIT_BOTTOM
		water.levels = [PIT_BOTTOM + 0.5, PIT_BOTTOM + 1.8, PIT_BOTTOM + 3.1, PIT_BOTTOM + 4.4]
		water.level = NICHE_LEVEL if solved else start[i]
		add_child(water)
		pit_water.append(water)
		# Four bronze marks on the far wall of each pit show its level.
		for mark in 4:
			Toon.part(self, Props.box_mesh(Vector3(1.4 - mark * 0.2, 0.08, 0.08)), Props.BRONZE, Vector3(PITS[i], water.levels[mark], PIT_Z + 2.46))
		var bell := _bell(Vector3(PITS[i], MIDDLE, PIT_Z - 5.0), 0.0, 0.8 + i * 0.25, 1.2)
		bell.rung.connect(func(_who: WallBell) -> void: ring_pit(i))
	statue = Node3D.new()
	statue.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(statue)
	Toon.part(statue, Props.box_mesh(Vector3(2.2, 0.3, 2.2)), Props.TIMBER, Vector3(0, 0.1, 0))
	Toon.part(statue, Toon.cone(0.55, 0.3, 1.6), Color("9fb4ae"), Vector3(0, 1.0, 0))
	Toon.part(statue, Toon.sphere(0.32), Color("9fb4ae"), Vector3(0, 2.05, 0))
	Toon.part(statue, Toon.cone(0.26, 0.1, 0.35), Props.BRONZE, Vector3(0.45, 1.3, -0.35))
	# A mast with a lamp, so the raft can be seen from the edge of a low pool.
	Toon.part(statue, Toon.cone(0.06, 0.06, 5.2), Props.TIMBER, Vector3(-0.85, 2.7, 0))
	DungeonKit.lantern(statue, Vector3(-0.85, 5.4, 0), 6.0)
	# The niche, with an outline of what belongs in it.
	DungeonKit.block(self, Vector3(54.4, MIDDLE, PIT_Z - 1.6), Vector3(57, MIDDLE + 0.25, PIT_Z + 1.6), DungeonKit.TRIM)
	statue_at = 3 if solved else 0
	statue.position = _statue_goal()


## The middle pool drains into the last one, so its bell moves both.
func ring_pit(index: int) -> void:
	if statue_at == 3:
		return
	var moved: Array[int] = [index]
	if index == 1:
		moved.append(2)
	for i in moved:
		pit_water[i].set_level((pit_water[i].level + 1) % 4)


func _statue_goal() -> Vector3:
	if statue_at == 3:
		return Vector3(55.7, MIDDLE + 0.3, PIT_Z)
	return Vector3(PITS[statue_at], pit_water[statue_at].surface_height(), PIT_Z)


func _float_statue(delta: float) -> void:
	var goal := _statue_goal()
	statue.position = statue.position.move_toward(goal, delta * 5.0) if absf(statue.position.x - goal.x) > 0.05 else goal
	if statue_at == 3 or statue.position != goal or pit_water.any(func(water: Basin) -> bool: return water.is_moving()):
		return
	if statue_at < 2 and pit_water[statue_at].level == pit_water[statue_at + 1].level:
		statue_at += 1
		Sfx.play(&"splash", statue.position, 0.0, 1.2)
	elif statue_at == 2 and pit_water[2].level == NICHE_LEVEL:
		statue_at = 3
		GameState.set_flag(&"d01:puzzle")
		_puzzle_door.set_open(true)
		Sfx.play(&"bell", statue.position, 4.0, 0.7)
		EventBus.notice.emit("The way opens")
		GameState.add_xp_share(0.15)
		EventBus.happened.emit("d01:puzzle")


func _build_warden_room() -> void:
	DungeonKit.floor_slab(self, 40, 48, -45, -37, MIDDLE)
	DungeonKit.floor_slab(self, 32, 56, -37, -13, MIDDLE)
	for side: float in [39.5, 48.5]:
		DungeonKit.wall(self, false, side, -45, -37, MIDDLE - 1, MIDDLE + 7)
	for z: float in [-37.0, -13.0]:
		DungeonKit.wall(self, true, z, 32, 56, MIDDLE - 1, MIDDLE + 8, [Vector3(44, 5, MIDDLE)])
	for side: float in [31.5, 56.5]:
		DungeonKit.wall(self, false, side, -37, -13, MIDDLE - 1, MIDDLE + 8)
	for at: Vector3 in [Vector3(34, MIDDLE + 3.6, -35), Vector3(54, MIDDLE + 3.6, -35), Vector3(34, MIDDLE + 3.6, -15), Vector3(54, MIDDLE + 3.6, -15)]:
		DungeonKit.lantern(self, at)
	# Standing water on one side: lead the Warden into it.
	var puddle := WaterPool.new()
	puddle.half_size = Vector2(5, 8)
	puddle.depth = 0.22
	puddle.position = Vector3(50, MIDDLE, -25)
	add_child(puddle)
	_echo_bell(2, Vector3(41.6, MIDDLE, -41.5), PI)
	_encounter("warden", Vector3(44, MIDDLE, -25), Vector2(11, 9.5), [[[WARDEN, Vector3(-4, 0, 4)]]],
			[_door(Vector3(44, MIDDLE, -13), 5)], [_door(Vector3(44, MIDDLE, -37), 5)])


func _build_twin_room() -> void:
	for side: float in [39.5, 48.5]:
		DungeonKit.wall(self, false, side, -13, 5, DEEP - 1, MIDDLE + 7)
	DungeonKit.ramp(self, Vector3(44, MIDDLE, -13), Vector3(44, DEEP, -1), 8)
	DungeonKit.floor_slab(self, 40, 48, -1, 5, DEEP)
	DungeonKit.floor_slab(self, 31, 57, 5, 31, DEEP)
	DungeonKit.wall(self, true, 5, 31, 57, DEEP - 1, DEEP + 9, [Vector3(44, 5, DEEP)])
	DungeonKit.wall(self, true, 31, 31, 57, DEEP - 1, DEEP + 9)
	DungeonKit.wall(self, false, 57.5, 5, 31, DEEP - 1, DEEP + 9)
	DungeonKit.wall(self, false, 30.5, 5, 31, DEEP - 1, DEEP + 9, [Vector3(18, 5, DEEP)])
	for at: Vector3 in [Vector3(33, DEEP + 3.8, 7), Vector3(55, DEEP + 3.8, 7), Vector3(33, DEEP + 3.8, 29), Vector3(55, DEEP + 3.8, 29)]:
		DungeonKit.lantern(self, at)
	twin_water = Basin.new()
	twin_water.position = Vector3(44, 0, 18)
	twin_water.size = Vector2(26, 26)
	twin_water.bottom = DEEP
	twin_water.levels = [DEEP + 0.04, DEEP + 0.55]
	twin_water.speed = 0.6
	add_child(twin_water)
	for bell: WallBell in [_bell(Vector3(34, DEEP, 11), PI * 0.75, 0.9, 6.0), _bell(Vector3(54, DEEP, 25), -PI * 0.25, 0.9, 6.0)]:
		bell.rung.connect(func(_who: WallBell) -> void: twin_water.set_level(1 - twin_water.level))
	_echo_bell(3, Vector3(41.6, DEEP, 1.5), PI)
	var last_door := _door(Vector3(30.5, DEEP, 18), 5, true)
	_encounter("twins", Vector3(44, DEEP, 18), Vector2(12, 11.5), [[[RILL, Vector3(-4, 0, 7)], [SILT, Vector3(4, 0, 7)]]],
			[last_door], [_door(Vector3(44, DEEP, 5), 5)])

	# The last passage, and Ondru's door.
	DungeonKit.floor_slab(self, 17, 31, 13, 23, DEEP)
	DungeonKit.wall(self, true, 12.5, 17, 31, DEEP - 1, DEEP + 7)
	DungeonKit.wall(self, true, 23.5, 17, 31, DEEP - 1, DEEP + 7)
	DungeonKit.wall(self, false, 16.5, 12, 24, DEEP - 1, DEEP + 7)
	DungeonKit.lantern(self, Vector3(24, DEEP + 3.6, 14))
	_echo_bell(4, Vector3(27, DEEP, 20.8), PI * 0.5)
	gate = Stillgate.new()
	gate.open_prompt = "Go to the one who is tolling"
	gate.is_open = true
	gate.position = Vector3(18.4, DEEP, 18)
	gate.rotation.y = PI * 0.5
	add_child(gate)
	gate.entered.connect(func() -> void: travel("res://world/regions/ondru_chamber.tscn"))


func spawn_enemy(at: Vector3, scene := ENEMIES[0], level := GameState.level) -> Enemy:
	var enemy := super(at, scene, level)
	if enemy is SluiceTwin:
		(enemy as SluiceTwin).pool = twin_water.pool
	return enemy


func _on_dialogue_action(action: String) -> void:
	if action == "find:school" and not GameState.has_flag(&"goal:d01_school"):
		GameState.set_flag(&"goal:d01_school")
		GameState.add_item(&"school_chalk")
		SaveGame.save()


func _after_defeat() -> void:
	GameState.set_flag(&"d01:fell")
	get_tree().reload_current_scene()
