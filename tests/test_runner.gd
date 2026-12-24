extends Node
## Run everything with tests/run.sh, or one group with:
## godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn -- combat
## Groups are independent, so they can run at the same time.

const ARENA := "res://world/regions/grey_cistern.tscn"
const VALLEY := "res://world/regions/dhunvale/dhunvale.tscn"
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
	elif not await _open_arena({"boss": CHAMBER, "valley": VALLEY, "story": VALLEY, "walk": VALLEY}.get(group, ARENA)):
		check("arena loads", false)
	else:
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
			_: check("known group", false, group)
	print("\n%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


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
	await get_tree().create_timer(2.5).timeout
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
	screen._set_open(true)
	check("the character screen opens and pauses", screen.visible and get_tree().paused)
	var click := InputEventAction.new()
	click.action = &"attack"
	click.pressed = true
	_arena.hud._unhandled_input(click)
	check("a stray click does not unpause behind it", get_tree().paused)
	screen._set_open(false)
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


func _run_path(valley: Arena, path: Array) -> bool:
	_player.place_at(ValleyShape.ground(path[0].x, path[0].y) + Vector3.UP * 0.3)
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


func _say(valley: Dhunvale, id: String, picks: Array) -> void:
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

	EventBus.happened.emit("enter_gate")
	check("no water in the canal yet", WaterPool.at(Vector3(-15, 10.6, 5)) == null)
	GameState.set_flag(&"ondru_released")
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
	check("the story reaches its end", Quests.is_done("water") and Quests.active.is_empty(), Quests.active)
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
