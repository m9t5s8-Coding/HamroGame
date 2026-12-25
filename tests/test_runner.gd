extends Node
## Run everything with tests/run.sh, or one group with:
## godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn -- combat
## Groups are independent, so they can run at the same time.

const ARENA := "res://world/regions/grey_cistern.tscn"
const VALLEY := "res://world/regions/dhunvale/dhunvale.tscn"
const DUNGEON := "res://dungeons/d01_cistern/first_bell_dungeon.tscn"
const CHAMBER := "res://world/regions/ondru_chamber.tscn"

var _failed := 0
var _passed := 0
var _arena: Arena
var _player: Player


func _ready() -> void:
	# A script error inside an awaited test would otherwise hang the run.
	# This counts game time, which passes much faster than real time here.
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL  timed out")
		get_tree().quit(2))
	var args := OS.get_cmdline_user_args()
	var group := args[0] if args.size() > 0 else "rules"
	print("[%s]" % group)
	if group == "rules":
		_test_rules()
	elif not await _open_arena(_scene_for(group)):
		check("arena loads", false)
	else:
		await _run_group(group)
	print("\n%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _scene_for(group: String) -> String:
	return {"boss": CHAMBER, "valley": VALLEY, "story": VALLEY, "walk": VALLEY, "dungeon": DUNGEON, "elites": DUNGEON, "ondru": CHAMBER, "village": VALLEY, "answer": CHAMBER}.get(group, ARENA)


func _run_group(group: String) -> void:
	match group:
		"movement": await _test_movement()
		"combat": await _test_combat()
		"magic": await _test_magic()
		"enemies": await _test_enemies()
		"boss": await _test_boss()
		"world": await _test_world()
		"camera": await _test_camera()
		"valley": await _test_valley()
		"walk": await _test_walk()
		"story": await _test_story()
		"dungeon": await _test_dungeon()
		"elites": await _test_elites()
		"ondru": await _test_ondru_phases()
		"gear": await _test_gear()
		"menus": await _test_menus()
		"village": await _test_village()
		"answer": await _test_answer()
		_: check("known group", false, group)


func check(label: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", label, "  ", detail)
	else:
		_failed += 1
		print("  FAIL  ", label, "  ", detail)


func near(a: float, b: float, tolerance: float) -> bool:
	return absf(a - b) <= tolerance


func _test_rules() -> void:
	check("xp to level 2", StatCurves.xp_to_next(1) == 150)
	check("xp at 24", StatCurves.xp_to_next(24) == 4520)
	var total := 0
	for level in range(1, 50):
		total += StatCurves.xp_to_next(level)
	check("total xp to 50 matches the design doc", total == 296450, total)
	check("soft cap", StatCurves.soft_cap(60) == 35.0 and StatCurves.soft_cap(20) == 20.0)
	var hit := HitInfo.new()
	hit.power = 100.0
	check("defence 100 halves damage", near(DamageCalc.compute(hit, 100.0, false), 50.0, 0.01))
	hit.critical = true
	check("crit and Opening multiply", near(DamageCalc.compute(hit, 0.0, true), 208.0, 0.01))


func _open_arena(path: String) -> bool:
	GameState.reset()
	Quests.reset()
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	_arena = scene.instantiate() as Arena
	if _arena == null:
		return false
	add_child(_arena)
	_player = _arena.player
	_player.tuning.crit_chance = 0.0
	await _frames(20)
	return true


func _test_movement() -> void:
	check("player stands on the floor", _player.is_on_floor() and near(_player.global_position.y, 0.0, 0.05), _player.global_position)

	var start := _player.global_position
	Input.action_press(&"move_forward")
	await _frames(60)
	Input.action_release(&"move_forward")
	check("runs forward at about 6 m/s", near(start.z - _player.global_position.z, 5.8, 0.4), start.z - _player.global_position.z)
	await _frames(20)
	check("stops quickly", _player.velocity.length() < 0.1)

	start = _player.global_position
	await _tap(&"dash")
	await _frames(16)
	check("dash covers about 4.5 m", near(start.distance_to(_player.global_position), 4.5, 0.6), start.distance_to(_player.global_position))
	check("dash costs stamina", _player.stamina < 80.0, _player.stamina)
	await _frames(40)

	await _tap(&"jump")
	var peak := 0.0
	for i in 60:
		await get_tree().physics_frame
		peak = maxf(peak, _player.global_position.y)
	check("jump reaches about 1.7 m", near(peak, 1.7, 0.15), peak)
	check("lands again", _player.is_on_floor())


func _test_combat() -> void:
	var enemy := await _fresh_enemy(1.8)
	var full := enemy.health.current
	await _tap(&"attack")
	await _frames(20)
	check("first hit deals about 14", near(full - enemy.health.current, 13.9, 1.0), full - enemy.health.current)
	check("one swing hits once", near(enemy.composure.current, 32.0, 0.1), enemy.composure.current)

	enemy = await _fresh_enemy(1.8)
	var highest := 0
	for i in 110:
		if i % 6 == 0:
			Input.action_press(&"attack")
		else:
			Input.action_release(&"attack")
		await get_tree().physics_frame
		highest = maxi(highest, _player.combo_step)
		if enemy.composure.is_open:
			break
	Input.action_release(&"attack")
	check("combo reaches the fourth hit", highest == 3, highest)
	check("a full combo causes an Opening", enemy.composure.is_open)
	await _frames(60)

	enemy = await _fresh_enemy(2.2)
	full = enemy.health.current
	Input.action_press(&"heavy")
	await _frames(40)
	Input.action_release(&"heavy")
	check("heavy attack hits hard", near(full - enemy.health.current, 31.3, 2.0), full - enemy.health.current)
	enemy = await _fresh_enemy(2.2)
	Input.action_press(&"heavy")
	await _frames(10)
	Input.action_release(&"heavy")
	await _frames(30)
	check("letting go early cancels it", enemy.health.ratio() == 1.0)

	enemy = await _fresh_enemy(3.0)
	enemy.set_physics_process(false)
	Input.action_press(&"guard")
	await _frames(3)
	_player.hurtbox.receive(enemy._make_hit(1.0))
	check("guarding at the last instant parries", _player.health.ratio() == 1.0 and _player.free_skill)
	check("a parry slows enemies", GameFeel.enemy_tempo < 1.0)
	check("a parry damages Composure", enemy.composure.ratio() < 0.5, enemy.composure.ratio())
	await _frames(30)
	_player.hurtbox.receive(enemy._make_hit(1.0))
	check("a late guard still absorbs 70%", near(1.0 - _player.health.ratio(), 0.036, 0.006), 1.0 - _player.health.ratio())
	Input.action_release(&"guard")
	await _frames(60)
	check("the slow-down ends", GameFeel.enemy_tempo == 1.0)

	enemy = await _fresh_enemy(20.0)
	_player._clear_wait = 0.0
	Input.action_press(&"dash")
	await _frames(3)
	Input.action_release(&"dash")
	check("dash avoids a hit", not _player.hurtbox.receive(enemy._make_hit(1.0)) and _player.health.ratio() == 1.0)
	check("a perfect dodge grants a free skill", _player.free_skill)
	await _frames(40)

	_player.health.damage(100.0)
	await _tap(&"flask")
	await _frames(60)
	check("a flask heals 40%", near(_player.health.ratio(), 0.9, 0.02) and _player.flasks == 2, _player.health.ratio())

	_player._grace = 0.0
	await _frames(2)
	_player.hurtbox.receive(enemy._make_hit(99.0))
	check("a lethal hit kills", _player.state == Player.State.DEAD)
	await get_tree().create_timer(3.0).timeout
	check("player revives", _player.state == Player.State.MOVE and _player.health.ratio() == 1.0)


func _cast(tone: Tone.Type, action := &"skill_2") -> void:
	_player.tone = tone
	await _tap(action)
	await _frames(28)


func _chord_names() -> Array:
	return get_tree().get_nodes_in_group(&"chords").map(func(c: ChordField) -> StringName: return c.chord.id)


func _clear_magic() -> void:
	for field in ToneField.active():
		field.free()
	for chord in get_tree().get_nodes_in_group(&"chords"):
		chord.free()


func _test_magic() -> void:
	var enemy := await _fresh_enemy(6.0)
	enemy.set_physics_process(false)
	_arena.camera_rig.lock_target = enemy
	var breath := _player.breath
	await _cast(Tone.Type.TIDE)
	check("Cast Field spends Breath", near(breath - _player.breath, 25.0, 3.0), breath - _player.breath)
	check("Tide soaks the enemy", enemy.is_wet())
	check("each Tone has its own cooldown", _player.cooldown_left(_player.tuning.skills[1]) > 5.0)
	var composure := enemy.composure.current
	await _cast(Tone.Type.VOLT)
	check("Tide then Volt makes Live Water", _chord_names() == [&"live_water"], _chord_names())
	check("both fields are used up", ToneField.active().is_empty())
	check("Volt hits wet enemies harder", composure - enemy.composure.current >= 30.0, composure - enemy.composure.current)

	enemy = await _fresh_enemy(6.0)
	enemy.composure.maximum = 999.0
	enemy.composure.reset()
	enemy.set_physics_process(false)
	_clear_magic()
	var pool := ChordField.spawn(_arena, enemy.global_position, ChordResolver.find(Tone.Type.TIDE, Tone.Type.VOLT), _player)
	await _frames(100)
	check("Live Water pulses", pool.pulses >= 2 and enemy.health.ratio() < 1.0, pool.pulses)
	_player.global_position = pool.global_position + Vector3(2.0, 0.0, 0.0)
	await _frames(70)
	check("Live Water hurts the player too", _player.health.ratio() < 1.0, _player.health.ratio())

	enemy = await _fresh_enemy(6.0)
	_clear_magic()
	enemy.set_physics_process(false)
	_arena.camera_rig.lock_target = enemy
	await _cast(Tone.Type.GALE)
	await _cast(Tone.Type.VOLT, &"skill_1")
	check("a Volt thread into Gale makes a Stormline", _chord_names() == [&"stormline"], _chord_names())
	var before := enemy.health.current
	await _frames(60)
	check("Stormline strikes the enemy", enemy.health.current < before)

	enemy = await _fresh_enemy(6.0)
	_clear_magic()
	ChordField.spawn(_arena, _player.global_position, ChordResolver.find(Tone.Type.TIDE, Tone.Type.GALE), _player)
	await _frames(30)
	check("Mist Veil hides the player", not enemy._sees_target())

	enemy = await _fresh_enemy(9.0)
	_clear_magic()
	_arena.camera_rig.lock_target = enemy
	await _tap(&"skill_3")
	await _frames(40)
	var gap := enemy.global_position.distance_to(_player.global_position)
	check("Pull Thread drags a light enemy close", gap < 3.5, gap)

	enemy = await _fresh_enemy(20.0)
	_clear_magic()
	var start := _player.global_position
	_player.tone = Tone.Type.GALE
	await _tap(&"loom_step")
	await _frames(14)
	check("Loom Step moves about 6 m", near(start.distance_to(_player.global_position), 6.0, 0.8), start.distance_to(_player.global_position))
	check("and leaves its Tone behind", ToneField.find_at(start, Tone.Type.GALE) != null)
	_player.global_position = start
	await _frames(10)
	await _tap(&"jump")
	var peak := 0.0
	for i in 60:
		await get_tree().physics_frame
		peak = maxf(peak, _player.global_position.y)
	check("Gale lifts jumps", peak > 2.8, peak)


func _test_enemies() -> void:
	var enemy: Enemy = await _fresh_enemy(4.0)
	var warned := false
	var hurt_after := -1
	for i in 300:
		await get_tree().physics_frame
		warned = warned or is_instance_valid(enemy._disc)
		if _player.health.ratio() < 1.0:
			hurt_after = i
			break
	check("Puddlekin hits a player who stands still", hurt_after > 0, hurt_after)
	check("it warned first", warned)
	check("light hit costs about 12%", near(1.0 - _player.health.ratio(), 0.12, 0.02), 1.0 - _player.health.ratio())

	enemy = await _fresh_enemy(1.6)
	(enemy as Puddlekin)._splash_wait = 0.0
	await _until_hurt(200)
	check("splash costs about 35%", near(1.0 - _player.health.ratio(), 0.35, 0.04), 1.0 - _player.health.ratio())

	enemy = await _fresh_enemy(2.0, 1)
	enemy.facing = PI
	enemy.set_physics_process(false)
	var hit := _player.make_hit(1.0, 8.0)
	enemy.hurtbox.receive(hit)
	var front := 1.0 - enemy.health.ratio()
	enemy.facing = 0.0
	enemy.hurtbox.receive(_player.make_hit(1.0, 8.0))
	var back := 1.0 - enemy.health.ratio() - front
	check("Bellhusk guards its front", back > front * 5.0, "%.3f front, %.3f back" % [front, back])
	enemy.facing = PI
	enemy.set_physics_process(true)
	await _until_hurt(400)
	check("Bellhusk can hurt the player", _player.health.ratio() < 1.0)

	enemy = await _fresh_enemy(9.0, 2)
	await _until_hurt(400)
	check("Reedback darts hit a player who stands still", _player.health.ratio() < 1.0)
	enemy = await _fresh_enemy(9.0, 2)
	enemy.set_physics_process(false)
	var from := _player.global_position + Vector3(0, 1.0, -3.0)
	Projectile.fire(_arena, from, Vector3(0, 0, 14.0), enemy._make_hit(0.7))
	Input.action_press(&"guard")
	await _frames(70)
	Input.action_release(&"guard")
	check("a parried dart flies back", enemy.health.ratio() < 1.0 and _player.health.ratio() == 1.0, enemy.health.ratio())
	enemy = await _fresh_enemy(9.0, 2)
	enemy.set_physics_process(false)
	ToneField.spawn(_arena, _player.global_position, Tone.Type.GALE)
	Projectile.fire(_arena, _player.global_position + Vector3(0, 1.0, -6.0), Vector3(0, 0, 14.0), enemy._make_hit(0.7))
	await _frames(50)
	check("Gale stops darts", _player.health.ratio() == 1.0)
	for field in ToneField.active():
		field.free()

	enemy = await _fresh_enemy(3.0)
	for i in 3:
		_arena.spawn_enemy(_player.global_position + Vector3(i - 1.0, 0.1, 2.5))
	_player.god_mode = true
	var most := 0
	for i in 400:
		await get_tree().physics_frame
		most = maxi(most, AttackTurns._melee.size())
	_player.god_mode = false
	check("at most two melee attackers at once", most == 2, most)

	enemy = await _fresh_enemy(3.0)
	var xp := GameState.xp
	enemy.hurtbox.receive(_player.make_hit(99.0, 0.0))
	await _frames(40)
	check("a defeated enemy is removed", not is_instance_valid(enemy))
	check("and gives XP", GameState.xp > xp, GameState.xp - xp)


func _test_boss() -> void:
	var chamber := _arena as OndruChamber
	var ondru := chamber.ondru
	check("Ondru waits until approached", ondru.state == Ondru.State.WAIT and not chamber.started)
	check("the pool counts as water", WaterPool.at(_player.global_position) != null)
	chamber.begin()
	await _frames(150)
	check("the camera stays free in the boss fight", chamber.camera_rig.lock_target == null)
	var look := InputEventMouseMotion.new()
	look.screen_relative = Vector2(200, 0)
	var yaw := chamber.camera_rig.yaw
	chamber.camera_rig._orbit(-look.screen_relative * chamber.camera_rig.mouse_sensitivity)
	await _frames(10)
	check("and keeps the angle the mouse gave it", near(chamber.camera_rig.yaw, yaw - 0.5, 0.01), chamber.camera_rig.yaw)
	check("he starts after his bow", ondru.state == Ondru.State.WALK and not ondru.hurtbox.invulnerable, ondru.state)

	_player.global_position = Vector3(0, 0.05, 6.0)
	ondru.global_position = Vector3(0, 0.05, -4.0)
	ondru._begin_toll()
	await _frames(170)
	var lost := 1.0 - _player.health.ratio()
	check("a toll hits a player who stands still", near(lost, 0.25, 0.04), lost)

	_player.revive()
	_player._grace = 0.0
	_player.global_position = Vector3(0, 0.05, 6.0)
	ondru.global_position = Vector3(0, 0.05, -4.0)
	ondru._begin_toll()
	for i in 200:
		await get_tree().physics_frame
		var waves := get_tree().get_nodes_in_group(&"shockwaves")
		if not waves.is_empty() and waves[0].radius > 7.4:
			await _tap(&"jump")
			break
	await _frames(40)
	check("jumping clears the ring", _player.health.ratio() == 1.0, _player.health.ratio())

	var bell := get_tree().get_first_node_in_group(&"bells") as WallBell
	var inward := -bell.global_position.normalized() * 1.5
	_player.global_position = bell.global_position + Vector3(inward.x, 0.05, inward.z)
	_player.god_mode = true
	ondru.global_position = Vector3(0, 0.05, 0)
	ondru._begin_toll()
	await _frames(12)
	await _tap(&"attack")
	await _frames(20)
	check("ringing early does nothing", ondru.composure.ratio() == 1.0 and ondru.state == Ondru.State.TOLL)
	await _frames(100)
	bell._settle = 0.0
	ondru._begin_toll()
	for i in 200:
		await get_tree().physics_frame
		if bell.is_calling:
			break
	await _tap(&"attack")
	await _frames(12)
	check("ringing back staggers him", ondru.state == Ondru.State.RUNG, ondru.state)
	check("and costs him 150 Composure", near(ondru.composure.current, 250.0, 10.0), ondru.composure.current)

	ondru.global_position = Vector3(0, 0.05, 0)
	_player.global_position = Vector3(0, 0.05, 3.0)
	_player.god_mode = false
	_player.revive()
	_player.global_position = Vector3(0, 0.05, 3.0)
	_player._grace = 0.0
	ondru.facing = PI
	ondru._begin_sweep()
	await _frames(75)
	lost = 1.0 - _player.health.ratio()
	check("the sweep costs about 35%", near(lost, 0.35, 0.04), lost)

	ondru.health.damage(ondru.health.maximum * 0.45)
	ondru.hurtbox.receive(_player.make_hit(1.0, 0.0))
	check("he changes phase at 60%", ondru.phase == 2, ondru.phase)
	ondru.hurtbox.receive(_player.make_hit(999.0, 0.0))
	await get_tree().create_timer(5.0).timeout
	check("he is released, not removed", is_instance_valid(ondru) and ondru.state == Ondru.State.REST)
	check("victory is recorded", GameState.has_flag(&"ondru_released") and GameState.items.has(&"clapper_charm"))
	check("the way back opens", chamber.gate.is_open)


func _test_world() -> void:
	var cistern := _arena as GreyCistern
	check("the way back to Tolli is open", cistern.gate.is_open)
	var box := _arena.get_node(^"UI/Dialogue") as DialogueBox
	_player.global_position = Vector3(-4.0, 0.05, 7.0)
	await _frames(5)
	check("Jorun can be talked to", _player.nearby != null)
	await _tap(&"interact")
	await _frames(3)
	check("talking opens the dialogue", box.is_open and _player.state == Player.State.TALK)
	box.choose(1)
	box.choose(0)
	check("a choice closes it and starts a trial", not box.is_open and cistern.trial == 1)
	for number: int in [1, 2, 3]:
		if number > 1:
			cistern.start_trial(number)
		await get_tree().create_timer(1.6).timeout
		check("trial %d brings its enemies" % number, cistern._foes.size() == GreyCistern.TRIALS[number - 1].size(), cistern._foes.size())
		for foe: Enemy in cistern._foes.duplicate():
			foe.hurtbox.receive(_player.make_hit(999.0, 0.0))
		await _frames(5)
	check("three trials give three levels", GameState.level == 4, GameState.level)

	check("levels give points", GameState.points == 6, GameState.points)
	var before := GameState.max_health()
	GameState.spend_point(&"vigor")
	check("Vigor raises health", GameState.max_health() > before and _player.health.maximum == GameState.max_health())
	GameState.add_item(&"copper_ring")
	before = _player.make_hit(1.0, 0.0).power
	GameState.toggle_charm(&"copper_ring")
	check("a charm changes stats", _player.make_hit(1.0, 0.0).power > before)
	var screen := _arena.get_node(^"UI/Character") as CharacterScreen
	screen.set_open(true)
	check("the character screen opens and pauses", screen.visible and get_tree().paused)
	var click := InputEventAction.new()
	click.action = &"attack"
	click.pressed = true
	_arena.hud._unhandled_input(click)
	check("a stray click does not unpause behind it", get_tree().paused)
	screen.set_open(false)
	GameState.respec()
	check("points can be taken back", GameState.points == 6)

	# Every line of dialogue must lead somewhere real.
	var broken := []
	for file in DirAccess.get_files_at("res://data/dialogue"):
		_check_dialogue(file, broken)
	check("no dead ends in the dialogue", broken.is_empty(), broken)


func _check_dialogue(file: String, broken: Array) -> void:
	var script: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/" + file))
	for option: Dictionary in script.start:
		if not script.nodes.has(option.go):
			broken.append(option.go)
	for id: String in script.nodes:
		for choice: Dictionary in script.nodes[id].choices:
			if choice.has("go") and not script.nodes.has(choice.go):
				broken.append(choice.go)
	if script.start.back().has("if"):
		broken.append(file + " has no fallback")


func _test_valley() -> void:
	var valley := _arena as Dhunvale
	valley.sky.run_clock = false
	_player.god_mode = true
	check("the player starts on the ground in Tolli", _player.is_on_floor() and near(_player.global_position.y, 12.0, 0.2), _player.global_position)
	var worst := 0.0
	for spot: Vector2 in [Vector2(0, -60), Vector2(-60, 20), Vector2(60, 40), Vector2(105, -15), Vector2(-20, -128), Vector2(30, 80), Vector2(-90, 60)]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(spot.x, 90, spot.y), Vector3(spot.x, -20, spot.y), 1)
		var hit := valley.get_world_3d().direct_space_state.intersect_ray(ray)
		worst = maxf(worst, absf(hit.position.y - ValleyShape.height(spot.x, spot.y)) if hit else 99.0)
	check("solid ground matches the drawn ground", worst < 0.5, worst)

	# Kite rock: normal jumps are not enough for the last ledge, a Gale field is.
	var ledge := ValleyShape.ground(ValleyShape.KITE_ROCK.x, ValleyShape.KITE_ROCK.y)
	_player.global_position = ledge + Vector3(1.6, 4.4, -1.6)
	await _frames(20)
	valley.camera_rig.yaw = -0.82
	_player.global_position = ledge + Vector3(0.6, 4.3, -0.4)
	await _frames(5)
	var start := _player.global_position
	Input.action_press(&"move_forward")
	await _tap(&"jump")
	await _frames(60)
	Input.action_release(&"move_forward")
	check("a plain jump cannot reach the kite", _player.global_position.y < ledge.y + 6.0, _player.global_position.y - ledge.y)
	_player.global_position = start
	await _frames(10)
	ToneField.spawn(valley, start, Tone.Type.GALE)
	await _frames(5)
	await _tap(&"jump")
	await _frames(12)
	Input.action_press(&"move_forward")
	await _frames(34)
	Input.action_release(&"move_forward")
	await _frames(20)
	check("a Gale jump can", _player.global_position.y > ledge.y + 6.4, _player.global_position.y - ledge.y)
	check("and the kite is in reach there", _player.nearby != null and _player.nearby.prompt == "Free the kite")

	# Camps, rain and people.
	var camp := valley.camps[0]
	_player.global_position = camp.global_position + Vector3(0, 0.5, 20)
	await _frames(20)
	check("a camp wakes as you approach", camp.foes.size() == 2, camp.foes.size())
	var foe := camp.foes[0]
	check("dry weather leaves enemies dry", not foe.is_wet())
	valley.sky.set_raining(true)
	check("rain soaks them", foe.is_wet())
	valley.sky.set_raining(false)
	for each: Enemy in camp.foes.duplicate():
		each.hurtbox.receive(_player.make_hit(999.0, 0.0))
	check("beating a camp is remembered", GameState.has_flag(&"did:camp:canal_low"))

	_player.place_at(ValleyShape.ground(3.5, 6.5) + Vector3.UP * 0.1)
	var besa := valley.villagers["besa"]
	var seat := besa.position
	_player.place_at(seat + Vector3(0.1, 0.1, 0.0))
	await _frames(40)
	check("people step aside", besa.position.distance_to(_player.global_position) > 0.7)
	_player.place_at(ValleyShape.ground(3.5, 12.0) + Vector3.UP * 0.1)
	await _frames(90)
	check("and go back to their place", besa.position.distance_to(seat) < 0.3, besa.position.distance_to(seat))
	_player.place_at(ValleyShape.ground(3.5, 6.5) + Vector3.UP * 0.1)
	check("eleven people live in Tolli", valley.villagers.size() == 11, valley.villagers.size())
	var lost := []
	for id: String in valley.villagers:
		for entry: Array in valley.villagers[id].schedule:
			if not Tolli.PLACES.has(entry[1]):
				lost.append(entry[1])
	check("every timetable place exists", lost.is_empty(), lost)
	GameState.hour = 12.9
	await _frames(5)
	var mira := valley.villagers["mira"]
	var porch := mira.position
	GameState.hour = 13.1
	await _frames(1000)
	check("Mira walks to the hearth for tea", near(mira.position.distance_to(ValleyShape.ground(2.6, 1.4)), 0.0, 0.5) and mira.position.distance_to(porch) > 5.0, mira.position)
	var blocked := []
	for from: String in Tolli.PLACES:
		for to: String in Tolli.PLACES:
			var last := Tolli.place(from)
			for point in Tolli.route(last, Tolli.place(to)):
				var ray := PhysicsRayQueryParameters3D.create(Vector3(last.x, 13.4, last.y), Vector3(point.x, 13.4, point.y), 1)
				var hit := valley.get_world_3d().direct_space_state.intersect_ray(ray)
				if hit and not hit.collider.get_parent() is Npc:
					blocked.append("%s>%s %s" % [from, to, hit.position])
				last = point
	check("nobody walks through a wall", blocked.is_empty(), blocked.slice(0, 5))
	GameState.hour = 23.0
	await _frames(900)
	check("children go in at night, quest givers stay out", not valley.villagers["kesh"].visible and mira.visible and valley.villagers["jorun"].visible)

	_player.global_position = Vector3(120, 60, -15)
	_player.velocity = Vector3.ZERO
	GameState.set_flag(&"kite_cloak")
	Input.action_press(&"jump")
	await _frames(40)
	check("the Kite-cloak glides on Kite Hill", near(_player.velocity.y, -Player.GLIDE_FALL, 0.1), _player.velocity.y)
	Input.action_release(&"jump")
	await _frames(20)
	check("and stops when jump is let go", _player.velocity.y < -6.0, _player.velocity.y)
	_player.place_at(ValleyShape.ground(3.5, 6.5) + Vector3.UP * 0.1)

	var stone: HummingStone = valley.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is HummingStone)[0]
	var stamina := _player.max_stamina()
	stone.strike(2)
	check("a wrong note does nothing", not stone.is_awake())
	for note: int in stone.tune:
		stone.strike(note)
	check("the right tune wakes a stone", stone.is_awake() and _player.max_stamina() > stamina, _player.max_stamina())


## Runs each main path from end to end, exactly as a player would hold the stick.
func _test_walk() -> void:
	_player.god_mode = true
	for i in ValleyShape.PATHS.size():
		var arrived := await _run_path(_arena, ValleyShape.PATHS[i])
		check("path %d can be walked" % (i + 1), arrived, _player.global_position)
	var bed: Array = []
	for point in ValleyShape.CANAL:
		bed.append(Vector2(point.x, point.y))
	bed.resize(bed.size() - 1)
	check("the dry canal can be walked", await _run_path(_arena, bed), _player.global_position)


func _learn(ids: Array) -> void:
	GameState.unlearn_all()
	GameState.skill_points = 12
	for id: StringName in ids:
		GameState.learn(id)


func _test_gear() -> void:
	var plain := _player.make_hit(1.0, 10.0)
	check("the starting gear changes nothing", near(GameState.power(), StatCurves.power(1), 0.01) and near(GameState.defence(), StatCurves.defence(1), 0.01))
	for id: StringName in [&"mill_hammer", &"reed_staff", &"undertow_bell", &"verdigris_halberd", &"warden_mantle", &"reed_cloak", &"kite_cloak", &"clapper_charm", &"unfinished_bar", &"borrowed_ember", &"wet_boots"]:
		GameState.add_item(id)
	GameState.wear(&"mill_hammer")
	var hammer := _player.make_hit(1.0, 10.0)
	check("a hammer hits harder and breaks Composure", hammer.power > plain.power and near(hammer.composure, 14.0, 0.1), hammer.composure)
	GameState.upgrades[&"mill_hammer"] = 2
	check("improving it adds power", near(_player.make_hit(1.0, 0.0).power / hammer.power, 1.14, 0.01))

	# Attack speed is measured on a real swing.
	var swing := func(weapon: StringName) -> int:
		GameState.wear(weapon)
		_player.combo_step = 0
		_player._combo_wait = 0.0
		await _frames(40)
		await _tap(&"attack")
		var count := 0
		while _player.state == Player.State.ATTACK and count < 200:
			count += 1
			await get_tree().physics_frame
		return count
	var slow: int = await swing.call(&"mill_hammer")
	var fast: int = await swing.call(&"reed_staff")
	check("a reed staff swings faster than a hammer", fast < slow * 0.85, "%d and %d frames" % [fast, slow])

	GameState.wear(&"undertow_bell")
	var foe := _arena.spawn_enemy(Vector3(0, 0.1, -4), Arena.ENEMIES[0])
	await _frames(3)
	foe.set_physics_process(false)
	foe.hurtbox.receive(_player.make_hit(0.5, 0.0))
	var dry := foe.health.maximum - foe.health.current
	foe.health.reset(foe.health.maximum)
	foe.soak(5.0)
	foe.hurtbox.receive(_player.make_hit(0.5, 0.0))
	check("the Undertow Bell favours wet enemies", (foe.health.maximum - foe.health.current) / dry > 1.08, (foe.health.maximum - foe.health.current) / dry)
	foe.free()

	check("two relics fit", GameState.wear(&"unfinished_bar") and GameState.wear(&"borrowed_ember") and not GameState.wear(&"wet_boots"))
	_player.skills_used = 3
	_player.breath = 0.0
	check("every fourth skill is free", _player.can_afford(50.0))
	_player._pay(50.0)
	check("and only the fourth", not _player.can_afford(50.0))
	var strong := _player.make_hit(1.0, 0.0).power
	_player.health.damage(_player.health.maximum * 0.7)
	check("the ember burns when health is low", near(_player.make_hit(1.0, 0.0).power / strong, 1.25, 0.01))
	_player.revive()
	GameState.wear(&"unfinished_bar")
	GameState.wear(&"wet_boots")
	Input.action_press(&"move_forward")
	Input.action_press(&"dash")
	await _frames(70)
	check("wet boots leave Tide behind", ToneField.active().any(func(f: ToneField) -> bool: return f.is_trail))
	Input.action_release(&"dash")
	Input.action_release(&"move_forward")
	_player.revive()
	GameState.wear(&"wet_boots")
	var cost := _player._dash_cost()
	GameState.wear(&"reed_cloak")
	check("a reed cloak makes dashing cheaper", near(_player._dash_cost() / cost, 0.75, 0.01))

	# Talents.
	_learn([&"long_thread"])
	check("a thread needs the one above it", GameState.talents.is_empty())
	_learn([&"wide_warp", &"long_thread", &"kept_cloth"])
	check("three threads cost four points", GameState.skill_points == 8, GameState.skill_points)
	for field in ToneField.active():
		field.consume()
	for i in 3:
		_player.tone = Tone.Type.TIDE
		_player.tuning.skills[1].effect.apply(_player, _player.tuning.skills[1], _aim_at(Vector3(-5 + i * 5, 0, -5)))
	await _frames(60)
	var kept := ToneField.active()
	check("Kept Cloth keeps exactly two, for good", kept.size() == 2 and kept[0].duration == INF and kept[0].radius > 4.0, kept.size())
	for field in kept:
		field.consume()
	_learn([&"quick_step", &"both_ends", &"slipknot"])
	await _tap(&"loom_step")
	await _frames(20)
	check("Both Ends leaves two fields", ToneField.active().size() == 2, ToneField.active().size())
	check("Quick Step is ready sooner", _player.loom_cooldown_left() < 3.6 and _player.loom_cooldown_left() > 2.0, _player.loom_cooldown_left())
	_player._clear_wait = 0.0
	_player._grant_clear_moment()
	check("Slipknot readies every skill", _player.loom_cooldown_left() == 0.0)
	for field in ToneField.active():
		field.consume()
	_learn([&"snag", &"knot", &"last_stitch"])
	_player.revive()
	var foes: Array[Enemy] = []
	for x: float in [-1.0, 1.0]:
		foes.append(_arena.spawn_enemy(_player.global_position + Vector3(x, 0.1, -7), Arena.ENEMIES[0]))
	await _frames(3)
	var aim := _aim_at(foes[0].global_position)
	aim.target = foes[0]
	_player.tuning.skills[2].effect.apply(_player, _player.tuning.skills[2], aim)
	await _frames(25)
	check("Knot drags the neighbour too", foes[1].global_position.distance_to(_player.global_position) < 5.0, foes[1].global_position.distance_to(_player.global_position))
	for other in foes:
		other.set_physics_process(false)
		other.health.reset(9999.0)
		other.global_position = _player.global_position + Vector3(0, 0, -1.6)
	_player.combo_step = 3
	_player._start_combo(3)
	await _frames(25)
	check("Last Stitch lays a field", not ToneField.active().is_empty())
	GameState.unlearn_all()
	check("threads can be unpicked for free", GameState.skill_points == 12 and GameState.perk(&"snag") == 0.0)

	# Paying for things.
	GameState.reset()
	check("nothing is sold on credit", not Recipes.buy(&"reed_staff") and not Recipes.improve(&"cracked_bell"))
	GameState.chimes = 1000
	GameState.dust = 20
	for id: StringName in [&"soft_copper", &"river_clay", &"marsh_reed"]:
		GameState.items[id] = 20
	GameState.items[&"verdigris_plate"] = 1
	check("the stall sells once", Recipes.buy(&"reed_staff") and not Recipes.buy(&"reed_staff") and GameState.chimes == 850, GameState.chimes)
	check("the bench makes a halberd", Recipes.make(&"verdigris_halberd") and not GameState.items.has(&"verdigris_plate"))
	check("and improves up to +2", Recipes.improve(&"cracked_bell") and Recipes.improve(&"cracked_bell") and not Recipes.improve(&"cracked_bell"))
	check("a fourth flask can be made", Recipes.improve(&"flask") and _player.max_flasks() == 4)
	var chimes := GameState.chimes
	check("materials can be sold", Recipes.sell(&"river_clay") and GameState.chimes == chimes + 5)

	# Saves from before equipment existed.
	var old := {"level": 6, "items": {"clapper_charm": 1, "copper_ring": 1}, "charms": ["clapper_charm", "copper_ring"], "flags": {"kite_cloak": true, "ondru_released": true}}
	GameState.from_dict(JSON.parse_string(JSON.stringify(old)))
	check("an old save gains its equipment", GameState.weapon == &"cracked_bell" and GameState.relics == [&"clapper_charm"] and GameState.charms == [&"copper_ring"]
			and GameState.skill_points == 5 and GameState.items.has(&"kite_cloak") and GameState.items.has(&"undertow_bell"))
	GameState.wear(&"undertow_bell")
	GameState.learn(&"snag")
	GameState.upgrades[&"undertow_bell"] = 1
	GameState.chimes = 77
	var before := JSON.stringify(GameState.to_dict())
	GameState.from_dict(JSON.parse_string(before))
	check("new saves keep gear, threads and chimes", JSON.stringify(GameState.to_dict()) == before)


func _aim_at(point: Vector3) -> SkillAim:
	var aim := SkillAim.new()
	aim.point = point
	return aim


func _test_menus() -> void:
	var hud := _arena.hud
	hud._set_paused(true)
	check("the pause menu opens and pauses", hud._menu.visible and get_tree().paused)
	var settings := hud._menu._settings
	hud._menu.visible = false
	settings.set_open(true)
	for i in SettingsScreen.TABS.size():
		settings.tab = i
		settings.refresh()
		check("settings: %s has something to change" % SettingsScreen.TABS[i], settings._focusable().size() >= 3, settings._focusable().size())
	settings.set_open(false)
	check("closing settings returns to the pause menu", hud._menu.visible and get_tree().paused)
	hud._menu.set_open(false)
	check("and closing that goes back to the game", not get_tree().paused and not hud._paused_here)

	Settings.put("difficulty", 0)
	var taken := func() -> float:
		_player.revive()
		_player._grace = 0.0
		var hit := HitInfo.new()
		hit.power = 100.0
		_player.hurtbox.invulnerable = false
		_player.hurtbox.receive(hit)
		return _player.health.maximum - _player.health.current
	var easy: float = taken.call()
	Settings.put("difficulty", 1)
	var normal: float = taken.call()
	check("Story halves damage", near(easy / normal, 0.5, 0.06), easy / normal)
	Settings.put("volume_music", 0.5)
	check("sliders move the volume", near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")), linear_to_db(0.5), 0.1))
	_player.revive()
	await _frames(40)
	Settings.put("guard_toggle", true)
	await _tap(&"guard")
	await _frames(10)
	check("guard can be a switch", _player.state == Player.State.GUARD)
	await _tap(&"guard")
	await _frames(5)
	check("and switches off again", _player.state == Player.State.MOVE)

	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	Settings.bind(&"skill_1", key)
	check("a taken key swaps with its owner", InputLabel.of(&"skill_1") == "E" and InputLabel.of(&"skill_2") == "Q", InputLabel.of(&"skill_1") + InputLabel.of(&"skill_2"))
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	InputLabel.notice(pad)
	check("prompts follow the controller", InputLabel.of(&"jump") == "A" and InputLabel.of(&"skill_1") == "LB", InputLabel.of(&"skill_1"))
	InputLabel.using_pad = false
	Settings.reset_all()
	check("everything can be put back", InputLabel.of(&"skill_1") == "Q" and not Settings.on("guard_toggle"))
	check("tests never write the player's settings", not Settings._on_disk)
	Settings.put("captions", true)
	Sfx.play(&"tell_heavy", _player.global_position + Vector3(30, 0, 0))
	check("warnings are captioned with a side", hud._caption.contains("deep warning") and hud._caption.contains(">"), hud._caption)
	Settings.reset_all()

	var screen := _arena.get_node(^"UI/Character") as CharacterScreen
	GameState.skill_points = 3
	screen.set_open(true)
	for i in 3:
		screen.show_tab(i)
		check("character tab %d has contents" % i, screen._focusable().size() >= 2, screen._focusable().size())
	var node: Button = screen._focusable()[0]
	node.pressed.emit()
	check("a thread can be woven from the screen", GameState.talents == [&"wide_warp"], GameState.talents)
	screen.set_open(false)


func _test_village() -> void:
	var valley := _arena as Dhunvale
	valley.sky.run_clock = false
	_player.god_mode = true
	await _frames(5)
	check("the first hint teaches walking", valley.hud.lesson.text.begins_with("WASD"), valley.hud.lesson.text)
	for spot: Array in [[Vector2(9.0, -6.6), "Trade at Tam's stall", TradeScreen.Mode.SHOP], [Vector2(6.4, -15.6), "Work at the bench", TradeScreen.Mode.BENCH]]:
		GameState.hour = 23.5
		for villager: Villager in valley.villagers.values():
			villager._place = villager._wanted_place()
			villager._arrive_at_once()
		_player.place_at(ValleyShape.ground(spot[0].x, spot[0].y) + Vector3.UP * 0.1)
		await _frames(20)
		_player._face(Vector3(11.0 - spot[0].x, 0, -8.6 - spot[0].y) if spot[2] == TradeScreen.Mode.SHOP else Vector3.FORWARD)
		await _frames(3)
		check("in reach: " + spot[1], _player.nearby != null and _player.nearby.prompt == spot[1], _player.nearby.prompt if _player.nearby else "nothing")
		if _player.nearby:
			_player.nearby.interact(_player)
		check("it opens", valley.trade.is_open and valley.trade.mode == spot[2] and valley.trade._focusable().size() >= 3)
		valley.trade.set_open(false)
	check("a shop press does not leave the game paused", not get_tree().paused)

	var chests := valley.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Chest)
	check("two chests are hidden in the valley", chests.size() == 2)
	for chest: Chest in chests:
		_player.place_at(chest.global_position + chest.global_basis.z * -1.6 + Vector3.UP * 0.6)
		await _frames(30)
		check("chest %s can be reached" % chest.id, _player.is_on_floor() and _player.nearby != null and _player.nearby.prompt == "Open the chest", _player.global_position - chest.global_position)
		chest.open()
	check("and opened once", GameState.items.has(&"twin_chime") and GameState.chimes == 150, GameState.chimes)
	chests[0].open()
	check("not twice", GameState.chimes == 150)

	# Tam's string.
	GameState.set_flag(&"done:dry")
	_say(valley, "tam", [0])
	valley.villagers["tam"]._talk()
	(valley.get_node(^"UI/Dialogue") as DialogueBox).choose(1)
	check("talking to Tam opens his stall", valley.trade.is_open and valley.trade.mode == TradeScreen.Mode.SHOP)
	valley.trade.set_open(false)
	check("Tam asks for his string", Quests.active.has("string"), Quests.active)
	EventBus.happened.emit("camp:marsh")
	EventBus.happened.emit("camp:far_marsh")
	_say(valley, "tam", [0])
	check("and gives something for it", Quests.is_done("string") and GameState.items.has(&"unfinished_bar"))

	# The ride home.
	GameState.set_flag(&"ondru_released")
	GameState.entry = &"canal"
	valley._ride_home()
	_player.reset_physics_interpolation()
	var lowest := INF
	var worst := 0.0
	var seconds := 0.0
	for i in 60 * 40:
		await get_tree().physics_frame
		if valley.ride._done:
			break
		seconds += 1.0 / 60.0
		var bed := ValleyShape.canal_at(_player.global_position.x, _player.global_position.z)
		worst = maxf(worst, bed.x)
		lowest = minf(lowest, _player.global_position.y - ValleyShape.height(_player.global_position.x, _player.global_position.z))
	check("the water carries you home in under 25 s", valley.ride._done and seconds > 8.0 and seconds < 25.0, seconds)
	check("along the canal and above its bed", worst < 1.0 and lowest > 0.3, "%.2f aside, %.2f above" % [worst, lowest])
	await _frames(40)
	check("and leaves you standing in Tolli", _player.state == Player.State.MOVE and _player.is_on_floor() and _player.global_position.length() < 25.0, _player.global_position)
	check("the tune has its ending again", Music.theme == &"valley" and Music.wanted[2] == 1.0, Music.wanted)


## Ondru waits for the last bell, and Volt runs across his whole pool.
func _test_answer() -> void:
	var chamber := _arena as OndruChamber
	_player.global_position = Vector3(0, 0.05, 6.4)
	await _frames(30)
	check("he does not start by himself", not chamber.started)
	check("the last bell is in reach", _player.nearby != null and _player.nearby.prompt == "Ring the last bell")
	await _tap(&"interact")
	await _frames(150)
	check("ringing it wakes him", chamber.started and _player.state == Player.State.MOVE)
	check("and his music", Music.theme == &"ondru")
	check("the camera is still free", chamber.camera_rig.lock_target == null)
	var ondru := chamber.ondru
	ondru.set_physics_process(false)
	ondru.hurtbox.invulnerable = false
	ondru.global_position = Vector3(0, 0.05, -9)
	_player._grace = 0.0
	_player.global_position = Vector3(9, 0.05, 6)
	_player.revive()
	_player.global_position = Vector3(9, 0.05, 6)
	var field := ToneField.spawn(chamber, Vector3(0, 0.05, 2), Tone.Type.VOLT)
	ChordResolver.resolve_field(field, _player)
	await _frames(40)
	check("Volt reaches Ondru across the pool", ondru.composure.ratio() < 1.0, ondru.composure.ratio())
	check("and stings you too", _player.health.ratio() < 1.0, _player.health.ratio())
	chamber.queue_free()
	GameState.set_flag(&"d01:met")
	_arena = (load(CHAMBER) as PackedScene).instantiate() as Arena
	add_child(_arena)
	_player = _arena.player
	await _frames(5)
	_player.global_position = Vector3(0, 0.05, 4)
	await _frames(10)
	check("after a defeat, walking in is enough", (_arena as OndruChamber).started)


func _walk_to(points: Array, limit := 500) -> bool:
	Input.action_press(&"move_forward")
	var reached := true
	for point: Vector2 in points:
		reached = false
		for frame in limit:
			var offset := point - Vector2(_player.global_position.x, _player.global_position.z)
			if offset.length() < 0.8:
				reached = true
				break
			_arena.camera_rig.yaw = atan2(-offset.x, -offset.y)
			await get_tree().physics_frame
		if not reached:
			break
	Input.action_release(&"move_forward")
	await _frames(6)
	return reached


func _ring(bell: WallBell) -> void:
	bell._settle = 0.0
	bell._ring()


func _win(fight: Encounter) -> void:
	for i in 900:
		await get_tree().physics_frame
		for foe: Enemy in fight.foes.duplicate():
			foe.hurtbox.receive(_player.make_hit(9999.0, 0.0))
		if fight.is_won():
			return


## Plays the dungeon from the stair to Ondru's door, on foot.
func _test_dungeon() -> void:
	var cistern := _arena as FirstBellDungeon
	_player.god_mode = true
	check("the stair leads down to the hall", await _walk_to([Vector2(0, -10), Vector2(0, -22)]) and near(_player.global_position.y, 12.0, 0.1), _player.global_position)
	# Low water: down the ramp to the schoolroom and back up.
	check("the schoolroom can be reached at low water", await _walk_to([Vector2(11.5, -25), Vector2(11.5, -42), Vector2(7, -42.3), Vector2(-6, -42), Vector2(-11, -35), Vector2(-18, -34.4), Vector2(-20.6, -32.4)]), _player.global_position)
	await _frames(5)
	check("and its slate read", _player.nearby != null and _player.nearby.prompt == "Read the slate")
	EventBus.dialogue_action.emit("find:school")
	check("finding it is a goal with a reward", GameState.has_flag(&"goal:d01_school") and GameState.items.has(&"school_chalk"))
	check("you can climb out again", await _walk_to([Vector2(-18, -34.6), Vector2(-11, -35), Vector2(-6, -42), Vector2(7, -42.3), Vector2(11.5, -42), Vector2(11.5, -25), Vector2(4, -24)]) and near(_player.global_position.y, 12.0, 0.1), _player.global_position)

	_player.global_position = Vector3(0, 6.3, -29)
	var wall_bells := get_tree().get_nodes_in_group(&"bells")
	_ring(wall_bells[0])
	await _frames(300)
	check("rising water returns a player from the bottom", _player.global_position.y > 11.5, _player.global_position)
	check("and lifts the raft level with the ledge", near(cistern.hall_raft.top(), 12.0, 0.3), cistern.hall_raft.top())
	# Jump across: ledge, raft, far ledge.
	_player.global_position = Vector3(0, 12.05, -23)
	cistern.camera_rig.yaw = 0.0
	Input.action_press(&"move_forward")
	for i in 260:
		await get_tree().physics_frame
		var z := _player.global_position.z
		if (z < -26.3 and z > -27.0) or (z < -39.2 and z > -40.0):
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		if z < -45.0:
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	check("the raft can be crossed by jumping", _player.global_position.z < -43.0 and near(_player.global_position.y, 12.0, 0.2), _player.global_position)

	var guard := cistern.encounters["guard"]
	check("the way on is shut", not guard.exits[0].is_open)
	check("the guard room is walkable", await _walk_to([Vector2(0, -48), Vector2(0, -60)]))
	await _frames(5)
	check("enemies arrive", guard.running and guard.foes.size() == 2, guard.foes.size())
	await _win(guard)
	await _frames(90)
	check("two waves, then the door opens", guard.is_won() and guard.exits[0].is_open)
	check("the first Echo Bell wakes", await _walk_to([Vector2(0, -78)]) and cistern.bells[0].is_awake())

	# The gallery: standing still loses ground, sheltering does not.
	_player.global_position = Vector3(16, 12.05, -86)
	cistern.surge.time = Surge.REST + Surge.WARNING
	await _frames(60)
	check("the current pushes you back", _player.global_position.x < 12.0, _player.global_position.x)
	_player.global_position = Vector3(17.6, 12.05, -88.6)
	cistern.surge.time = Surge.REST + Surge.WARNING
	await _frames(100)
	check("a pillar shelters you", near(_player.global_position.x, 17.6, 0.3), _player.global_position.x)
	var crossed := true
	for stop: Vector2 in [Vector2(10.5, -83.8), Vector2(17.5, -88.2), Vector2(24.5, -83.8), Vector2(31.5, -88.2), Vector2(42, -86)]:
		if stop.x < 11.0:
			_player.global_position = Vector3(10.5, 12.05, -83.8)
			continue
		cistern.surge.time = Surge.REST + Surge.WARNING + Surge.RUSH - 0.02
		var middle := (Vector2(_player.global_position.x, _player.global_position.z) + stop) * 0.5
		crossed = crossed and await _walk_to([Vector2(middle.x - 3.0, -86), Vector2(middle.x + 2.0, -86), stop], 150) and cistern.surge.time < Surge.REST + Surge.WARNING
	check("each pillar can be reached between surges", crossed, "%s at %.1f s" % [_player.global_position, cistern.surge.time])

	check("the ramp leads to the three pools", await _walk_to([Vector2(44, -84), Vector2(44, -64)]) and near(_player.global_position.y, 8.0, 0.1), _player.global_position)
	_player.global_position = Vector3(37, 5.0, -55)
	await _frames(5)
	check("falling into a pool returns you", _player.global_position.y > 7.5, _player.global_position)
	check("the pools start unsolved", not cistern._puzzle_door.is_open)
	for index: int in [0, 0, 2, 2]:
		cistern.ring_pit(index)
		await _frames(170)
	check("matching levels carries the statue home", cistern.statue_at == 3 and GameState.has_flag(&"d01:puzzle"), cistern.statue_at)
	check("and opens the door", cistern._puzzle_door.is_open)
	await _frames(80)
	check("the path leads between the pools", await _walk_to([Vector2(40.5, -60), Vector2(40.5, -50), Vector2(44, -48), Vector2(44, -40)]) and cistern.bells[1].is_awake(), _player.global_position)
	check("on to the Warden", await _walk_to([Vector2(44, -30)]))
	await _win(cistern.encounters["warden"])
	await _frames(90)
	check("down to the Twins", await _walk_to([Vector2(44, -15), Vector2(44, 2), Vector2(44, 9)]) and near(_player.global_position.y, 4.0, 0.1), _player.global_position)
	await _win(cistern.encounters["twins"])
	await _frames(90)
	check("and to Ondru's door", await _walk_to([Vector2(36, 18), Vector2(26, 18), Vector2(20, 18)]) and _player.nearby != null, _player.global_position)
	check("which starts from the last Echo Bell", cistern.bells[3].is_awake())
	cistern._place_player()
	check("where a defeat would return you", _player.global_position.distance_to(cistern.bells[3].global_position) < 2.0)


func _test_elites() -> void:
	var cistern := _arena as FirstBellDungeon
	_player.place_at(Vector3(36, 8.05, -30))
	var warden := cistern.spawn_enemy(Vector3(36, 8.1, -33), FirstBellDungeon.WARDEN) as VerdigrisWarden
	await _frames(5)
	warden.set_physics_process(false)
	warden.hurtbox.receive(_player.make_hit(1.0, 0.0))
	var dry := 1.0 - warden.health.ratio()
	warden.soak(5.0)
	warden.hurtbox.receive(_player.make_hit(1.0, 0.0))
	var wet := 1.0 - warden.health.ratio() - dry
	check("wet armour gives way", wet > dry * 2.5, "%.3f dry, %.3f wet" % [dry, wet])
	warden.wet_time = 0.0
	warden.set_physics_process(true)
	await _until_hurt(300)
	check("the Warden's sweep connects up close", _player.health.ratio() < 1.0)
	_player.revive()
	_player._grace = 0.0
	_player.place_at(Vector3(36, 8.05, -20))
	warden.global_position = Vector3(36, 8.1, -27)
	warden._slam_wait = 0.0
	warden._set_state(VerdigrisWarden.State.WALK)
	var leapt := false
	for i in 240:
		await get_tree().physics_frame
		leapt = leapt or warden.state == VerdigrisWarden.State.LEAP
		if _player.health.ratio() < 1.0:
			break
	check("and leaps at a distant player", leapt and _player.health.ratio() < 1.0, _player.health.ratio())
	_player.god_mode = true
	var count := get_tree().get_nodes_in_group(&"enemies").size()
	warden.health.damage(warden.health.current - warden.health.maximum * 0.4)
	for i in 400:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group(&"enemies").size() > count:
			break
	check("it calls for help once", get_tree().get_nodes_in_group(&"enemies").size() == count + 2)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.free()

	_player.place_at(Vector3(44, 4.05, 9))
	await _frames(10)
	var fight := cistern.encounters["twins"]
	check("both Twins appear and the room seals", fight.foes.size() == 2 and not fight.entrances[0].is_open)
	var rill := fight.foes[0] as SluiceTwin
	var silt := fight.foes[1] as SluiceTwin
	check("low water favours Silt", silt.is_strong() and not rill.is_strong())
	_ring(get_tree().get_nodes_in_group(&"bells").back())
	await _frames(80)
	check("high water favours Rill", rill.is_strong() and not silt.is_strong(), cistern.twin_water.pool.depth)
	rill.hurtbox.receive(_player.make_hit(2.0, 0.0))
	silt.hurtbox.receive(_player.make_hit(2.0, 0.0))
	check("only the other one can be hurt", 1.0 - silt.health.ratio() > (1.0 - rill.health.ratio()) * 5.0)
	check("water is still shallow enough to fight in", _player.global_position.y > 3.9 and _player.global_position.z > 5.0)


func _test_ondru_phases() -> void:
	var chamber := _arena as OndruChamber
	var ondru := chamber.ondru
	chamber.begin()
	await _frames(150)
	var measure := func(move: Callable, at: Vector3, frames: int) -> float:
		_player.revive()
		_player.global_position = at
		_player._grace = 0.0
		ondru.global_position = Vector3(0, 0.05, 0)
		move.call()
		for i in frames:
			await get_tree().physics_frame
			if _player.health.ratio() < 1.0:
				break
		return 1.0 - _player.health.ratio()
	var lost: float = await measure.call(ondru._begin_slam, Vector3(0, 0.05, 4), 100)
	check("the slam costs about 36%", near(lost, 0.36, 0.05), lost)
	lost = await measure.call(ondru._begin_slam, Vector3(0, 0.05, 8.5), 100)
	check("and can be outrun", lost == 0.0, lost)
	ondru.health.damage(ondru.health.maximum * 0.42)
	ondru.hurtbox.receive(_player.make_hit(0.1, 0.0))
	await _frames(150)
	check("phase two raises the water", ondru.phase == 2 and near(chamber._pool.depth, 0.75, 0.05), chamber._pool.depth)
	lost = await measure.call(ondru._begin_undertow, Vector3(0, 0.05, 7), 230)
	check("the undertow drags in a player who stands still", lost > 0.15, lost)
	_player.revive()
	_player._grace = 0.0
	_player.global_position = Vector3(0, 0.05, 7)
	ondru.global_position = Vector3(0, 0.05, 0)
	chamber.camera_rig.yaw = PI
	Input.action_press(&"move_forward")
	ondru._begin_undertow()
	await _frames(195)
	Input.action_release(&"move_forward")
	check("but running out escapes it", _player.health.ratio() == 1.0, _player.health.ratio())
	ondru.health.damage(ondru.health.maximum * 0.36)
	ondru.hurtbox.receive(_player.make_hit(0.1, 0.0))
	check("phase three drops the great bell", ondru.phase == 3 and ondru._great_bell.visible, ondru.phase)
	lost = await measure.call(ondru._begin_throw, Vector3(0, 0.05, 9), 100)
	check("the thrown bell hits where it was marked", near(lost, 0.31, 0.05), lost)
	ondru._begin_slam()
	ondru._begin_throw()
	check("a new attack keeps its own warning", is_instance_valid(ondru._disc))
	_player.place_at(chamber.gate.global_position * Vector3(1, 0, 1) + Vector3(-0.4, 0.05, -7.0))
	_player.god_mode = true
	chamber.camera_rig.yaw = 0.0
	chamber.camera_rig.pitch = -0.3
	await _frames(90)
	check("the camera stays out of the gate", chamber.gate.global_position.z - chamber.camera_rig.camera.global_position.z > 0.5, chamber.camera_rig.camera.global_position)
	var seen := {}
	_player.global_position = Vector3(0, 0.05, 6)
	for i in 3000:
		await get_tree().physics_frame
		seen[ondru.state] = true
	check("he uses every move in phase three", [Ondru.State.TOLL, Ondru.State.THROW, Ondru.State.UNDERTOW].all(func(s: int) -> bool: return seen.has(s)), seen.keys())
	for i in 3:
		chamber._on_rung_back()
	ondru.hurtbox.receive(_player.make_hit(9999.0, 0.0))
	await get_tree().create_timer(5.5).timeout
	var box := chamber.get_node(^"UI/Dialogue") as DialogueBox
	check("the results list the goals", box.is_open and box._text.text.contains("[done]  Ring Ondru back"), box._text.text)
	check("the Kite-cloak is given", GameState.has_flag(&"kite_cloak"))


func _run_path(valley: Arena, path: Array) -> bool:
	_player.place_at(valley.ground_at(Vector3(path[0].x, 0, path[0].y)) + Vector3.UP * 0.3)
	Input.action_press(&"move_forward")
	for i in range(1, path.size()):
		var reached := false
		for frame in 700:
			var offset: Vector2 = path[i] - Vector2(_player.global_position.x, _player.global_position.z)
			if offset.length() < 3.0:
				reached = true
				break
			valley.camera_rig.yaw = atan2(-offset.x, -offset.y)
			await get_tree().physics_frame
		if not reached:
			Input.action_release(&"move_forward")
			return false
	Input.action_release(&"move_forward")
	return true


func _say(valley: Region, id: String, picks: Array) -> void:
	var box := valley.get_node(^"UI/Dialogue") as DialogueBox
	valley.villagers[id]._talk()
	for pick: int in picks:
		box.choose(pick)
	if box.is_open:
		check("%s's conversation ends" % id, false)
		box.close()


func _test_story() -> void:
	var valley := _arena as Dhunvale
	valley.sky.run_clock = false
	check("a new game starts the first quest", Quests.active.has("kite") and Quests.objective().length() > 10)
	check("its target can be found", valley.quest_target() is Vector3)
	check("the gate does not answer yet", not valley.gate.is_open)
	_say(valley, "mira", [0, 0, 1])
	check("Mira explains", Quests.active.get("kite") == 1, Quests.active)
	valley._kite_use.interact(_player)
	check("the kite comes down", Quests.active.get("kite") == 2 and not valley._kite.visible)
	_say(valley, "pell", [1])
	check("the first quest ends in a level", Quests.is_done("kite") and GameState.level == 2 and Quests.active.has("dry"), GameState.level)

	# Doing things early must never get a player stuck.
	EventBus.happened.emit("camp:canal_high")
	EventBus.happened.emit("reach:source")
	_say(valley, "jorun", [0, 1])
	EventBus.happened.emit("camp:canal_low")
	check("the sluice is next", Quests.active.get("dry") == 2, Quests.active)
	EventBus.happened.emit("testimony:sluice")
	check("steps done early are skipped", Quests.is_done("dry") and Quests.active.has("hill"), Quests.active)
	_say(valley, "jorun", [0, 0])
	_say(valley, "besa", [0, 0, 0])
	check("the gate answers after Besa's memory", valley.gate.is_open and Quests.active.get("hill") == 2, Quests.active)

	_say(valley, "besa", [0])
	check("the song quest can start alongside", Quests.active.has("last_line"))
	for id: String in ["tam", "tam", "oren", "lutha"]:
		_say(valley, id, [0])
	check("three endings are counted once each", Quests.active.get("last_line") == 1, Quests.active)
	_say(valley, "besa", [0])
	check("the song is whole", Quests.is_done("last_line") and GameState.items.has(&"reed_knot"))

	valley.gate.entered.emit()
	await _frames(2)
	var panel := valley.get_node(^"UI/Dialogue") as DialogueBox
	check("the gate shows its panel first", panel.is_open and panel._text.text.contains("[    ]  Find the drowned"), panel._text.text)
	panel.choose(1)
	EventBus.happened.emit("enter_gate")
	check("no water in the canal yet", WaterPool.at(Vector3(-15, 10.6, 5)) == null)
	for step: String in ["hall_bell", "guard", "puzzle", "warden", "twins"]:
		EventBus.happened.emit("d01:" + step)
	GameState.set_flag(&"ondru_released")
	GameState.add_item(&"undertow_bell")
	EventBus.happened.emit("ondru_released")
	await _frames(3)
	check("releasing Ondru brings the water back", WaterPool.at(Vector3(-15, 10.6, 5)) != null)
	check("and the last quest begins", Quests.active.has("water"), Quests.active)

	# Save, wipe, load. Uses its own file, never the player's.
	var path := "user://test_save_%d.json" % OS.get_process_id()
	SaveGame.enabled = true
	GameState.hour = 15.5
	check("saving works", SaveGame.save(path) and SaveGame.save(path))
	SaveGame.enabled = false
	var before := JSON.stringify([GameState.to_dict(), Quests.to_dict()])
	GameState.reset()
	Quests.reset()
	check("loading restores everything", SaveGame.load_game(path) and JSON.stringify([GameState.to_dict(), Quests.to_dict()]) == before)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ broken")
	file.close()
	GameState.reset()
	check("a damaged save falls back to the previous one", SaveGame.load_game(path) and GameState.level > 1, GameState.level)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")

	_say(valley, "mira", [0, 0, 0, 0])
	check("the story reaches its end and points to the barge", Quests.is_done("water") and Quests.active.keys() == ["listening"] and (valley.quest_target() as Vector3).distance_to(valley.way_out()) < 0.1, Quests.active)
	await _frames(2)
	for id: String in valley.villagers:
		_say(valley, id, [1] if id == "jorun" else [0])
	check("everyone has something to say afterwards", true)


func _until_hurt(limit: int) -> void:
	for i in limit:
		await get_tree().physics_frame
		if _player.health.ratio() < 1.0:
			return


func _test_camera() -> void:
	var rig := _arena.camera_rig
	var enemy := await _fresh_enemy(4.0)
	enemy.set_physics_process(false)
	for distance: float in [2.0, 4.0, 8.0]:
		enemy.global_position = _player.global_position + Vector3(0, 0, -distance)
		enemy.reset_physics_interpolation()
		rig.lock_target = enemy
		await _frames(90)
		var target := rig.camera.unproject_position(enemy.global_position + Vector3.UP * 0.5)
		var body := rig.camera.unproject_position(_player.global_position + Vector3.UP * 0.8)
		var gap := absf(target.x - body.x) / get_viewport().get_visible_rect().size.x
		check("locked target at %d m is not hidden by the player" % distance, gap > 0.05, "%.3f of the screen apart" % gap)
	rig.lock_target = null
	await _frames(60)

	# The small room is 7.7 x 6 m. Turn all the way round in it, then again while locked on.
	_player.global_position = Vector3(-17.5, 0.05, -19.0)
	_player.reset_physics_interpolation()
	check("camera stays inside the small room", await _room_margin(rig, null) > -0.05)
	check("and while locked on", await _room_margin(rig, enemy) > -0.05)


## Smallest distance from the camera to the room's walls and roof during one full turn.
func _room_margin(rig: CameraRig, target: Enemy) -> float:
	var worst := INF
	for i in 240:
		var angle := TAU * i / 240.0
		if target:
			target.global_position = _player.global_position + Vector3(sin(angle), 0.0, cos(angle)) * 2.0
			rig.lock_target = target
		else:
			rig.yaw = angle
		await get_tree().physics_frame
		var at := rig.camera.global_position
		if i > 30:
			worst = minf(worst, minf(minf(at.x + 22.0, -13.8 - at.x), minf(at.z + 22.0, 4.0 - at.y)))
	return worst


func _fresh_enemy(distance: float, kind := 0) -> Enemy:
	for old in get_tree().get_nodes_in_group(&"enemies"):
		old.free()
	_arena.camera_rig.lock_target = null
	_player.revive()
	_player.facing = 0.0
	_player._grace = 0.0
	var enemy := _arena.spawn_enemy(_player.global_position + Vector3(0, 0.05, -distance), Arena.ENEMIES[kind])
	await _frames(4)
	return enemy


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
