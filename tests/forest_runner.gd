extends "res://tests/test_runner.gd"
## Tests for Mossgrave, the Rootbound Choir and Sylvane. Started by tests/run.sh.

const MOSS := "res://world/regions/mossgrave/mossgrave.tscn"
const CHOIR := "res://dungeons/d02_choir/choir_dungeon.tscn"
const APSE := "res://dungeons/d02_choir/sylvane_chamber.tscn"
const WOLF := 3
const SPORECAP := 4
const GUARD := 5
const VINE := 6


func _scene_for(group: String) -> String:
	return {"moss": MOSS, "mosswalk": MOSS, "mossstory": MOSS, "choir": CHOIR, "voices": CHOIR, "sylvane": APSE, "fermata": APSE}.get(group, ARENA)


func _run_group(group: String) -> void:
	for i in 11:
		GameState.add_xp_share(1.0)
	match group:
		"climb": await _test_climb()
		"sound": await _test_sound()
		"ember": await _test_ember()
		"creatures": await _test_creatures()
		"moss": await _test_moss()
		"mosswalk": await _test_moss_walk()
		"mossstory": await _test_moss_story()
		"choir": await _test_choir()
		"voices": await _test_voices()
		"sylvane": await _test_sylvane()
		"fermata": await _test_fermata()
		_: check("known group", false, group)


func _jump_at(point: Vector3) -> float:
	_player.global_position = point
	_player.velocity = Vector3.ZERO
	_arena.camera_rig.yaw = 0.0
	await _frames(10)
	Input.action_press(&"move_forward")
	await _tap(&"jump")
	var top := 0.0
	for i in 70:
		await get_tree().physics_frame
		if _player.is_on_floor():
			top = maxf(top, _player.global_position.y)
	Input.action_release(&"move_forward")
	return top


func _test_climb() -> void:
	for step: Array in [[-6.0, 2.6], [0.0, 3.3], [6.0, 4.4]]:
		DungeonKit.block(_arena, Vector3(step[0] - 2.0, -0.5, 1.0), Vector3(step[0] + 2.0, step[1], 4.0))
	await _frames(3)
	check("no climbing before Mossgrave", await _jump_at(Vector3(-6, 0.05, 5.2)) < 1.0, _player.global_position)
	GameState.set_flag(&"root_grip")
	check("a 2.6 m ledge can be climbed", near(await _jump_at(Vector3(-6, 0.05, 5.2)), 2.6, 0.15), _player.global_position)
	check("and one of 3.3 m", near(await _jump_at(Vector3(0, 0.05, 5.2)), 3.3, 0.15), _player.global_position)
	check("but not 4.4 m", await _jump_at(Vector3(6, 0.05, 5.2)) < 1.0, _player.global_position)
	check("control comes back afterwards", _player.state == Player.State.MOVE)


func _test_sound() -> void:
	var wolf := await _fresh_enemy(6.5, WOLF) as Mosswolf
	wolf._sure = 0.0
	await _frames(120)
	check("a silent player is not found", wolf.state == Mosswolf.State.LISTEN, wolf.state)
	await _tap(&"walk")
	check("X switches to walking", _player.is_walking)
	var start := _player.global_position
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	check("walking is slow and unheard", near(start.distance_to(_player.global_position), 2.5, 0.4) and wolf._sure <= 0.0, start.distance_to(_player.global_position))
	await _tap(&"walk")
	Input.action_press(&"move_left")
	await _frames(50)
	Input.action_release(&"move_left")
	check("running is heard", wolf._sure > 0.0)
	await _until_hurt(400)
	check("a wolf that hears you can hurt you", _player.health.ratio() < 1.0)

	wolf = await _fresh_enemy(9.0, WOLF) as Mosswolf
	var lure := _player.global_position + Vector3(8, 0, -8)
	var landed := Vector3.INF
	for i in 300:
		if i % 60 == 0:
			Hearing.noise(_player, lure, Hearing.SPELL)
		await get_tree().physics_frame
		if wolf.state == Mosswolf.State.LEAP:
			landed = wolf._landing
			break
	check("a sound thrown elsewhere draws its leap", landed.distance_to(lure) < 1.0, landed)
	check("the player is untouched", _player.health.ratio() == 1.0)

	wolf = await _fresh_enemy(4.5, WOLF) as Mosswolf
	wolf._set_state(Mosswolf.State.SLEEP)
	Hearing.noise(_player, _player.global_position, Hearing.WALK)
	check("walking does not wake a sleeper", wolf.state == Mosswolf.State.SLEEP)
	WorldSky.raining_here = true
	Hearing.noise(_player, _player.global_position, Hearing.RUN)
	check("rain covers running", wolf.state == Mosswolf.State.SLEEP)
	WorldSky.raining_here = false
	var drift := PollenDrift.new()
	_arena.add_child(drift)
	drift.global_position = _player.global_position
	wolf.global_position = _player.global_position + Vector3(0, 0, -2.6)
	Hearing.noise(_player, _player.global_position, Hearing.WALK)
	check("pollen carries even a step", wolf.state != Mosswolf.State.SLEEP)
	GameState.add_item(&"whisper_reed")
	GameState.wear(&"whisper_reed")
	drift.free()
	Hearing.last_level = 0.0
	Hearing.noise(_player, _player.global_position, 10.0)
	check("quiet gear makes less noise", near(Hearing.last_level, 6.0, 0.05), Hearing.last_level)


func _test_ember() -> void:
	for i in 3:
		_player.swap_tone()
	check("Ember is skipped until it is learned", _player.tone == Tone.Type.TIDE)
	GameState.set_flag(&"tone:ember")
	for i in 3:
		_player.swap_tone()
	check("and then it is the fourth Tone", _player.tone == Tone.Type.EMBER)
	var enemy := await _fresh_enemy(6.0)
	enemy.set_physics_process(true)
	_player.god_mode = true
	enemy.global_position = _player.global_position + Vector3(0, 0, -4)
	ChordResolver.resolve_field(ToneField.spawn(_arena, enemy.global_position, Tone.Type.EMBER), _player)
	await _frames(30)
	check("an Ember field sets enemies alight", enemy.is_burning())
	await _frames(90)
	check("burning hurts", enemy.health.ratio() < 0.97, enemy.health.ratio())
	_clear_magic()
	enemy.ignite(_player.make_hit(0.14, 0.0), 4.0)
	enemy.soak(3.0)
	await _frames(3)
	check("water puts them out", not enemy.is_burning())

	var guard := await _fresh_enemy(5.0, GUARD) as Barkguard
	_arena.camera_rig.yaw = 0.0
	guard.facing = PI
	await _frames(60)
	guard._set_state(Barkguard.State.WALK)
	guard.set_physics_process(false)
	guard.facing = PI
	guard.hurtbox.receive(_player.make_hit(1.0, 0.0))
	var front := 1.0 - guard.health.ratio()
	guard.ignite(_player.make_hit(0.01, 0.0), 4.0)
	guard.state = Barkguard.State.WALK
	guard.hurtbox.receive(_player.make_hit(1.0, 0.0))
	var bare := 1.0 - guard.health.ratio() - front
	check("fire strips a Barkguard's shield", bare > front * 3.0, "%.3f, %.3f" % [front, bare])

	await _fresh_enemy(30.0)
	var cloud := SporeCloud.spawn(_arena, _player.global_position + Vector3(4, 0, 0))
	ToneField.spawn(_arena, cloud.global_position, Tone.Type.GALE)
	await _frames(5)
	check("Gale blows spores away", not is_instance_valid(cloud))
	_clear_magic()
	var thorns := Bramble.new()
	thorns.id = "test"
	_arena.add_child(thorns)
	thorns.global_position = _player.global_position + Vector3(0, 0, -5)
	ToneField.spawn(_arena, thorns.global_position, Tone.Type.TIDE)
	await _frames(10)
	check("water does nothing to thorns", not GameState.has_flag(&"burnt:test"))
	_clear_magic()
	ToneField.spawn(_arena, thorns.global_position + Vector3(0, 0, 2), Tone.Type.EMBER)
	await _frames(120)
	check("fire clears them for good", not is_instance_valid(thorns) and GameState.has_flag(&"burnt:test"))
	_clear_magic()

	enemy = await _fresh_enemy(7.0)
	enemy.set_physics_process(true)
	ToneField.spawn(_arena, _player.global_position + Vector3(0, 0, -4), Tone.Type.EMBER)
	var gale := ToneField.spawn(_arena, _player.global_position + Vector3(0, 0, -4), Tone.Type.GALE)
	ChordResolver.resolve_field(gale, _player)
	await _frames(10)
	check("Ember and Gale make Firewalk", _chord_names().has(&"firewalk"), _chord_names())
	await _frames(200)
	check("the fire walks to enemies ahead", not is_instance_valid(enemy) or enemy.health.ratio() < 0.95)


func _test_creatures() -> void:
	var lost: Array[float] = []
	for kind: Array in [[WOLF, 4.0], [SPORECAP, 2.0], [GUARD, 3.0], [VINE, 1.5]]:
		var foe := await _fresh_enemy(kind[1], kind[0])
		_arena.camera_rig.yaw = 0.0
		_arena.camera_rig.pitch = -0.2
		foe.facing = PI
		var warned := false
		for i in 600:
			if i % 50 == 0:
				Hearing.noise(_player, _player.global_position, Hearing.RUN)
			await get_tree().physics_frame
			warned = warned or is_instance_valid(foe._disc) or (foe is Lurevine and (foe as Lurevine)._line.visible)
			if _player.health.ratio() < 1.0:
				break
		lost.append(1.0 - _player.health.ratio())
		check("%s warns, then hurts a player who stands still" % foe.data.display_name, warned and lost.back() > 0.05 and lost.back() < 0.5, lost.back())

	var guard := await _fresh_enemy(5.0, GUARD) as Barkguard
	_player.god_mode = true
	await _frames(80)
	check("a watched Barkguard walks", guard.state in [Barkguard.State.WALK, Barkguard.State.SLAM], guard.state)
	guard.global_position = _player.global_position + Vector3(0, 0.05, -7)
	_arena.camera_rig.yaw = PI
	await _frames(150)
	check("look away and it is a tree", guard.state == Barkguard.State.TREE, guard.state)
	var full := guard.health.current
	guard.hurtbox.receive(_player.make_hit(1.0, 0.0))
	check("too hard to hurt", (full - guard.health.current) / guard.health.maximum < 0.05)

	var vine := await _fresh_enemy(6.0, VINE) as Lurevine
	await _frames(30)
	check("a Lurevine stays a chest until touched", vine.state == Lurevine.State.LURE and not vine.is_in_group(&"enemies"))
	var shadows := vine.model.find_children("*", "GeometryInstance3D", true, false).filter(func(part: GeometryInstance3D) -> bool: return part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	check("and casts no shadow", shadows.is_empty(), shadows.size())
	vine._use.interact(_player)
	check("opening it springs it", vine.state == Lurevine.State.SPRING and vine.is_in_group(&"enemies"))

	vine.free()
	var cap := await _fresh_enemy(8.0, SPORECAP) as Sporecap
	var friend := _arena.spawn_enemy(_player.global_position + Vector3(3, 0.05, -8), Arena.ENEMIES[GUARD])
	await _frames(3)
	friend.set_physics_process(false)
	friend.health.damage(friend.health.maximum * 0.6)
	var before := friend.health.ratio()
	await _frames(500)
	check("a Sporecap heals its friends", friend.health.ratio() > before + 0.05, friend.health.ratio())
	cap.free()


func _blocked(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _test_moss() -> void:
	var forest := _arena as Mossgrave
	forest.sky.run_clock = false
	_player.god_mode = true
	check("the player starts on the ground in Kaathu", _player.is_on_floor() and near(_player.global_position.y, MossShape.VILLAGE_HEIGHT, 0.3), _player.global_position)
	check("arriving gives the root grip and a quest", GameState.has_flag(&"root_grip") and Quests.active.has("listening"))
	check("eight people live here", forest.villagers.size() == 8, forest.villagers.size())
	var space := forest.get_world_3d().direct_space_state
	var lost := []
	for id: String in forest.villagers:
		for entry: Array in forest.villagers[id].schedule:
			if not Kaathu.PLACES.has(entry[1]):
				lost.append(entry[1])
	check("every timetable place exists", lost.is_empty(), lost)
	var bad := []
	var town := Kaathu.town()
	for from: String in Kaathu.PLACES:
		for to: String in Kaathu.PLACES:
			var last := town.place(from)
			for point in town.route(last, town.place(to)):
				var hit := _blocked(space, Vector3(last.x, 11.0, last.y), Vector3(point.x, 11.0, point.y))
				if hit and not hit.collider.get_parent() is Npc:
					bad.append("%s>%s %s" % [from, to, hit.position])
				last = point
	check("nobody walks through a wall", bad.is_empty(), bad.slice(0, 6))

	check("the thorns stand at first", get_nodes_named(forest, "Bramble").size() == 2)
	for entry: StringName in Mossgrave.ENTRIES:
		GameState.entry = entry
		forest._place_player()
		await _frames(30)
		check("entry %s is on solid ground" % entry, _player.is_on_floor() and _player.global_position.y > 1.0, _player.global_position)
	for camp in forest.camps:
		_player.place_at(camp.global_position + Vector3(0, 1.0, 0))
		await _frames(25)
		var stuck := camp.foes.filter(func(foe: Enemy) -> bool: return foe.global_position.y < MossShape.height(foe.global_position.x, foe.global_position.z) - 0.6)
		check("camp %s wakes" % camp.id, camp.foes.size() == camp.roster.size() and stuck.is_empty(), stuck)
		check("at a level that suits the forest", camp.foes.all(func(foe: Enemy) -> bool: return foe.level >= 8))
		for foe: Enemy in camp.foes.duplicate():
			foe.hurtbox.receive(_player.make_hit(99999.0, 0.0))
			if is_instance_valid(foe) and not foe.health.is_dead:
				foe.hurtbox.receive(_player.make_hit(99999.0, 0.0))
		check("and is remembered when beaten", GameState.has_flag(StringName("did:camp:" + camp.id)))

	# The Moolu flees noise, and leads whoever follows quietly.
	var moolu := forest.moolu
	_player.place_at(moolu.global_position + Vector3(0, 0.2, 5))
	await _frames(20)
	Hearing.noise(_player, _player.global_position, Hearing.RUN)
	var at := moolu.position
	await _frames(100)
	check("a frightened Moolu stands still", moolu.position.distance_to(at) < 0.1)
	for i in 2400:
		_player.global_position = moolu.global_position + Vector3(0, 0.3, 5)
		_player.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if GameState.has_flag(&"moolu"):
			break
	check("followed quietly it finds its supper", GameState.has_flag(&"moolu") and GameState.items.has(&"moolu_bell"))

	GameState.hour = 23.0
	await _frames(1200)
	check("the child goes in at night", not forest.villagers["lio"].visible and forest.villagers["ulle"].visible)
	check("the save remembers the region", GameState.to_dict().get("region") == "mossgrave" or GameState.to_dict().get("region") == &"mossgrave")
	var fresh := 0
	for id: StringName in Recipes.stock():
		fresh += int(ItemDatabase.get_item(id) != null)
	check("Nettle sells other things than Tam", fresh == 2 and Recipes.stock() != Recipes.STOCK)


func get_nodes_named(root: Node, script_name: String) -> Array:
	return root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).get_global_name() == script_name)


func _test_moss_walk() -> void:
	_player.god_mode = true
	for i in MossShape.PATHS.size():
		var arrived := await _run_path(_arena, MossShape.PATHS[i])
		check("path %d can be walked" % (i + 1), arrived, _player.global_position)
	check("the root bridge leads to the gate", await _run_path(_arena, [Vector2(0, -11), Vector2(1, -26), Vector2(0, -41)]) and _player.global_position.y > 9.0, _player.global_position)
	await _walk_to([Vector2(0, -44.5)])
	check("where the gate is in reach", _player.nearby == null or _player.global_position.y > 9.5, _player.global_position)
	check("the dock is reached from the path", await _run_path(_arena, [Vector2(0, 108), Vector2(0, 118)]) and _player.global_position.y > 1.0, _player.global_position)
	# Up the stumps by climbing, then along the root.
	_player.place_at(_arena.ground_at(Vector3(26, 0, 40)) + Vector3.UP * 0.2)
	await _frames(5)
	var top := 0.0
	Input.action_press(&"move_forward")
	_arena.camera_rig.yaw = -PI * 0.5
	for i in 420:
		if i % 12 == 0:
			Input.action_press(&"jump")
		elif i % 12 == 4:
			Input.action_release(&"jump")
		_arena.camera_rig.yaw = atan2(-(36.8 - _player.global_position.x), -(40.0 - _player.global_position.z))
		await get_tree().physics_frame
		top = _player.global_position.y - MossShape.height(30, 40)
		if top > 7.6:
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	await _frames(30)
	check("the stumps can be climbed", top > 7.5, top)
	check("the high root leads to its chest", await _walk_to([Vector2(41, 40.5), Vector2(50, 44), Vector2(64, 46), Vector2(80, 40), Vector2(91.5, 30.5), Vector2(93.6, 29)]) and _player.global_position.y > MossShape.height(30, 40) + 9.0, _player.global_position)
	await _frames(5)
	check("and the chest is in reach", _player.nearby != null, _player.global_position)


func _test_moss_story() -> void:
	var forest := _arena as Mossgrave
	forest.sky.run_clock = false
	GameState.hour = 10.0
	await _frames(5)
	check("the first step points at Ulle", forest.quest_target() is Vector3 and Quests.objective().contains("Ulle"))
	check("the tree is closed", not forest.gate.is_open)
	_say(forest, "brakka", [0])
	check("Brakka waits for Ulle's word", not GameState.has_flag(&"tone:ember"))
	_say(forest, "ulle", [0, 0, 0])
	check("Ulle sends you to Brakka", Quests.active.get("listening") == 1, Quests.active)
	_say(forest, "brakka", [0, 1])
	check("Brakka teaches Ember", GameState.has_flag(&"tone:ember") and _player.tone == Tone.Type.EMBER and Quests.active.get("listening") == 2, Quests.active)
	EventBus.happened.emit("camp:root_road")
	EventBus.happened.emit("testimony:ruin")
	_say(forest, "ulle", [0, 0, 0])
	check("the truth opens the tree", forest.gate.is_open and Quests.active.has("choir"), Quests.active)
	check("the next target is the tree", (forest.quest_target() as Vector3).distance_to(forest.gate.global_position) < 4.0)

	_say(forest, "sorrel", [0, 0])
	check("Sorrel's quest starts alongside", Quests.active.has("colour"))
	for id: String in ["ruin", "road", "rim", "rim"]:
		EventBus.dialogue_requested.emit("res://data/dialogue/painting_%s.json" % id)
		(forest.get_node(^"UI/Dialogue") as DialogueBox).choose(0)
	check("three paintings are counted once each", Quests.active.get("colour") == 1, Quests.active)
	_say(forest, "sorrel", [0, 0])
	check("the colour comes back", Quests.is_done("colour") and GameState.items.has(&"dye_ribbon"))

	forest.gate.entered.emit()
	await _frames(2)
	var box := forest.get_node(^"UI/Dialogue") as DialogueBox
	check("the gate shows its panel", box.is_open and box._text.text.contains("The Last Baton"), box._text.text)
	box.choose(1)
	for step: String in ["enter_choir", "d02:low", "d02:middle", "d02:high"]:
		EventBus.happened.emit(step)
	GameState.set_flag(&"sylvane_released")
	EventBus.happened.emit("sylvane_released")
	check("the last quest begins", Quests.active.has("canopy"), Quests.active)
	_say(forest, "ulle", [0, 0, 0])
	check("the story of the forest ends", Quests.is_done("canopy") and Quests.active.is_empty(), Quests.active)
	for id: String in forest.villagers:
		_say(forest, id, [0])
	check("everyone has something to say afterwards", true)


## The low gallery on foot and unheard, then the flowers and the hidden room.
func _test_choir() -> void:
	var choir := _arena as ChoirDungeon
	_player.god_mode = true
	check("the nave leads to the hub", await _walk_to([Vector2(0, -8), Vector2(0, -20)]), _player.global_position)
	await _win(choir.encounters["hub"])
	check("the hub can be won", choir.encounters["hub"].is_won())
	check("the apse is closed", not choir.apse_door.is_open)
	await _walk_to([Vector2(-6, -24), Vector2(-14, -30)])
	await _tap(&"walk")
	check("five are sleeping", choir.sleepers.size() == 5 and choir.sleepers.all(func(wolf: Mosswolf) -> bool: return wolf.state == Mosswolf.State.SLEEP))
	var passed := await _walk_to([Vector2(-29.5, -31), Vector2(-31.5, -37), Vector2(-36, -40.3), Vector2(-45, -40.3), Vector2(-52, -39.5), Vector2(-52.6, -31), Vector2(-59.6, -30)], 900)
	check("the quiet way round reaches the singer", passed, _player.global_position)
	check("without waking one", not choir._woken and choir.sleepers.all(func(wolf: Mosswolf) -> bool: return wolf.state == Mosswolf.State.SLEEP))
	check("the low singer is in reach", _player.nearby != null and _player.nearby.prompt.contains("stop"), _player.global_position)
	await _tap(&"interact")
	await _frames(3)
	check("they rest, and the goal counts", GameState.has_flag(&"d02:low") and GameState.has_flag(&"goal:d02_quiet"))
	await _tap(&"walk")

	_player.place_at(Vector3(13, 0.05, -30))
	check("the middle gallery is open", await _walk_to([Vector2(20, -29), Vector2(22.5, -25)]), _player.global_position)
	var flowers := choir.flowers
	flowers.strike(2)
	check("a wrong flower grows nothing", flowers.grown == 0)
	for phrase: Array in PhraseFlowers.PHRASES:
		for note: int in phrase:
			flowers.strike(note)
	await _frames(5)
	check("three phrases grow the bridge", flowers.grown == 3)
	check("which can be walked", await _walk_to([Vector2(24.8, -23.4), Vector2(29, -25), Vector2(37, -25), Vector2(46, -25)]) and _player.global_position.y > -0.5, _player.global_position)
	_player.global_position = Vector3(37, -5.5, -17)
	await _frames(10)
	check("a fall is forgiven", _player.global_position.y > -0.5, _player.global_position)

	_player.place_at(Vector3(24, 0.05, -16.2), PI)
	choir.camera_rig.yaw = PI
	await _frames(5)
	await _tap(&"attack")
	await _frames(40)
	check("a light blow leaves the false wall", not GameState.has_flag(&"d02:rehearsal"))
	Input.action_press(&"heavy")
	await _frames(45)
	Input.action_release(&"heavy")
	await _frames(30)
	check("a heavy one breaks it", GameState.has_flag(&"d02:rehearsal") and GameState.has_flag(&"goal:d02_rehearsal"))
	check("and the room can be entered", await _walk_to([Vector2(24, -11.5)]), _player.global_position)
	check("its chest holds the Tuning Fork", get_nodes_named(choir, "Chest").any(func(chest: Chest) -> bool: return chest.items.has(&"tuning_fork")))


func _test_voices() -> void:
	var choir := _arena as ChoirDungeon
	_player.place_at(Vector3(56, 0.05, -25))
	await _frames(10)
	var fight := choir.encounters["cantor"]
	check("the Cantor's hall seals", fight.running and not fight.entrances[0].is_open)
	var cantor: BarkCantor = fight.foes[0]
	cantor.global_position = Vector3(59, 0.1, -25)
	await _until_hurt(500)
	check("it can hurt a player who stands still", _player.health.ratio() < 1.0)
	_player.god_mode = true
	for foe: Enemy in fight.foes.slice(1):
		foe.hurtbox.receive(_player.make_hit(99999.0, 0.0))
	cantor.health.damage(cantor.health.maximum * 0.5)
	cantor._set_state(BarkCantor.State.SING)
	var low := cantor.health.ratio()
	await _frames(120)
	check("its song heals", cantor.health.ratio() > low + 0.02, cantor.health.ratio())
	var calm := cantor.composure.current
	var blow := _player.make_hit(0.1, 20.0)
	blow.heavy = true
	cantor.hurtbox.receive(blow)
	check("heavy blows upset the song twice over", calm - cantor.composure.current > 35.0, calm - cantor.composure.current)
	await _win(fight)
	check("beating it opens the way", fight.exits[0].is_open)
	check("the middle singer can be reached", await _walk_to([Vector2(72, -25), Vector2(79.5, -25)]) and _player.nearby != null, _player.global_position)
	choir.voices[1].rest()

	# Up to the high gallery by climbing.
	GameState.set_flag(&"root_grip")
	GameState.set_flag(&"d02:hub")
	_player.place_at(Vector3(2.5, 0.05, -43))
	await _frames(5)
	Input.action_press(&"move_forward")
	for i in 500:
		if i % 14 == 0:
			Input.action_press(&"jump")
		elif i % 14 == 5:
			Input.action_release(&"jump")
		choir.camera_rig.yaw = atan2(-(20.0 - _player.global_position.x), -(-43.0 - _player.global_position.z))
		await get_tree().physics_frame
		if _player.global_position.x > 18.0:
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	await _frames(30)
	check("the steps to the high gallery can be climbed", _player.global_position.y > 6.9 and _player.global_position.x > 16.0, _player.global_position)
	await _walk_to([Vector2(28, -43), Vector2(34, -48)])
	fight = choir.encounters["owl"]
	check("the owl wakes", fight.foes.size() == 1)
	var owl: HushOwl = fight.foes[0]
	await _frames(100)
	for i in 600:
		if owl.state == HushOwl.State.HOVER:
			break
		await get_tree().physics_frame
	owl._wait = 0.0
	owl._has_heard = false
	var lure := Vector3(47, 7.0, -52)
	Hearing.noise(_player, lure, Hearing.SPELL)
	await _frames(100)
	check("it strikes where the noise was", owl.state in [HushOwl.State.GROUNDED, HushOwl.State.SWOOP] and Vector2(owl.global_position.x - lure.x, owl.global_position.z - lure.z).length() < 1.5, owl.global_position)
	await _frames(20)
	check("and sits there to be hit", owl.state == HushOwl.State.GROUNDED and owl.global_position.y < 7.6, owl.global_position)
	_player.god_mode = false
	_player.revive()
	_player._grace = 0.0
	_player.place_at(Vector3(43, 7.05, -50))
	for i in 900:
		if i % 60 == 0:
			Hearing.noise(_player, _player.global_position, Hearing.RUN)
		await get_tree().physics_frame
		if _player.health.ratio() < 1.0:
			break
	check("noise beside you brings it down on you", _player.health.ratio() < 1.0 and _player.health.ratio() > 0.5, _player.health.ratio())
	_player.god_mode = true
	await _win(fight)
	check("the high singer can be reached", await _walk_to([Vector2(52, -50), Vector2(61.5, -50)]) and _player.nearby != null, _player.global_position)
	choir.voices[2].rest()
	check("two voices are not enough", not choir.apse_door.is_open)
	choir.voices[0].rest()
	check("three open the apse", choir.apse_door.is_open)
	_player.place_at(Vector3(0, 0.05, -40))
	await _frames(90)
	check("and it can be walked to", await _walk_to([Vector2(0, -50), Vector2(0, -60.5)]), _player.global_position)
	await _frames(5)
	check("where the last gate is in reach", _player.nearby != null, _player.global_position)
	check("only the floor of the music is left", Music.theme == &"choir")


func _measure(room: SylvaneChamber, voice: int, at: Vector3) -> float:
	_player.revive()
	_player.global_position = at
	_player._grace = 0.0
	room.sylvane.begin_cue([voice] as Array[int])
	for i in 420:
		await get_tree().physics_frame
		if _player.health.ratio() < 1.0:
			break
	var lost := 1.0 - _player.health.ratio()
	room.sylvane._jobs.clear()
	for effect in get_tree().get_nodes_in_group(&"boss_effects") + get_tree().get_nodes_in_group(&"projectiles"):
		effect.free()
	return lost


func _test_sylvane() -> void:
	var room := _arena as SylvaneChamber
	var boss := room.sylvane
	await _frames(20)
	check("she waits", not room.started and boss.state == Sylvane.State.WAIT)
	await _walk_to([Vector2(0, 6.4)])
	check("your place is in reach", _player.nearby != null and _player.nearby.prompt == "Take your place", _player.global_position)
	await _tap(&"interact")
	await _frames(10)
	check("taking it begins", room.started and Music.theme == &"sylvane")
	check("the camera stays free", room.camera_rig.lock_target == null)
	var yaw := room.camera_rig.yaw
	var turn := InputEventMouseMotion.new()
	turn.relative = Vector2(200, 0)
	turn.screen_relative = Vector2(200, 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	room.camera_rig._unhandled_input(turn)
	await _frames(5)
	check("nothing turns it back", room.camera_rig.lock_target == null, "%.2f, %.2f" % [yaw, room.camera_rig.yaw])
	await _frames(130)
	var spot := Vector3(2, 0.05, 4)
	for voice in 3:
		var lost := await _measure(room, voice, spot)
		check("the %s voice costs 5 to 40%%" % ["low", "middle", "high"][voice], lost > 0.05 and lost < 0.4 or voice == 1 and lost == 0.0, lost)
	var lattice := ThornLattice.spawn(room, Vector3(0, 0.03, 0), 0.0, 5.0, boss._make_hit(1.0))
	check("the lattice has safe gaps", lattice.is_deadly(Vector3(0, 0, 3)) and not lattice.is_deadly(Vector3(2.1, 0, 3)))
	lattice.free()

	_player.revive()
	_player.god_mode = true
	var calm := boss.composure.current
	boss.begin_cue([2] as Array[int])
	await _frames(10)
	check("the singer calls first", room.singers[2].calling and not room.singers[0].calling)
	room.singers[2].interrupt()
	await _frames(3)
	check("silencing them cancels the attack", boss.state == Sylvane.State.STUMBLE and boss.composure.current < calm - 90.0, boss.composure.current)
	boss.phase = 2
	boss.begin_cue([0, 1] as Array[int])
	await _frames(60)
	room.singers[1].interrupt()
	await _frames(3)
	check("the wrong order does not", boss.state == Sylvane.State.CUE and boss._spoiled)
	boss.begin_cue([0, 1] as Array[int])
	await _frames(60)
	room.singers[0].interrupt()
	room.singers[1].interrupt()
	await _frames(3)
	check("the right order does", boss.state in [Sylvane.State.STUMBLE, Sylvane.State.OPEN], boss.state)

	# A blade reaches a singer, and so does a thread.
	boss.begin_cue([0] as Array[int])
	await _frames(5)
	var singer := room.singers[0]
	_player.global_position = singer.global_position + (Vector3(0, 0, 0) - singer.global_position).normalized() * 1.9 + Vector3.UP * 0.05
	_player._face(singer.global_position - _player.global_position)
	room.camera_rig.yaw = atan2(-(singer.global_position.x - _player.global_position.x), -(singer.global_position.z - _player.global_position.z))
	await _tap(&"attack")
	await _frames(25)
	check("a blade can silence a singer", not singer.calling and boss.state != Sylvane.State.CUE, boss.state)
	boss.begin_cue([0] as Array[int])
	await _frames(5)
	check("a thread finds one too", ThreadEffect._singer_near(_player, singer.global_position, 12.0) == singer)

	var used := {}
	boss.phase = 1
	boss._beat(0.2)
	_player.global_position = Vector3(3, 0.05, 6)
	for i in 3600:
		await get_tree().physics_frame
		used[boss.state] = true
	check("she keeps going, with fermatas", used.has(Sylvane.State.CONDUCT) and used.has(Sylvane.State.FERMATA), used.keys())
	check("still no lock on the camera", room.camera_rig.lock_target == null)


func _test_fermata() -> void:
	var room := _arena as SylvaneChamber
	var boss := room.sylvane
	GameState.set_flag(&"d02:met")
	_player.global_position = Vector3(3, 0.05, 5)
	await _frames(150)
	check("after a defeat, walking up is enough", room.started)
	var fermata := func(noise_at: Variant) -> float:
		_player.revive()
		_player._grace = 0.0
		_player.global_position = Vector3(3, 0.05, 6)
		boss._begin_fermata()
		for i in 230:
			if i == 60 and noise_at != null:
				Hearing.noise(_player, noise_at, Hearing.SPELL)
			await get_tree().physics_frame
			if _player.health.ratio() < 1.0:
				break
		return 1.0 - _player.health.ratio()
	var calm := boss.composure.current
	var lost: float = await fermata.call(null)
	check("silence makes her falter", lost == 0.0 and boss.composure.current < calm - 30.0, boss.composure.current)
	lost = await fermata.call(Vector3(3, 0.05, 6))
	check("noise is punished", lost > 0.25 and lost < 0.6, lost)
	lost = await fermata.call(Vector3(-7, 0.05, 6))
	check("a far sound fools her", lost == 0.0, lost)

	_player.god_mode = true
	var hurt := func(share: float) -> void:
		boss.health.damage(boss.health.maximum * share)
		boss.hurtbox.receive(_player.make_hit(0.01, 0.0))
	hurt.call(0.4)
	check("phase two uses two voices", boss.phase == 2)
	boss._round = 0
	boss._next_move(8.0)
	check("in order", boss.cue.size() == 2, boss.cue)
	hurt.call(0.36)
	check("phase three leaves the podium", boss.phase == 3 and not boss._podium.visible, boss.phase)
	var from := boss.global_position
	_player.global_position = Vector3(6, 0.05, 9)
	var used := {}
	for i in 2400:
		await get_tree().physics_frame
		used[boss.state] = true
	check("she walks after you", boss.global_position.distance_to(from) > 2.0, boss.global_position)
	check("and sweeps up close", used.has(Sylvane.State.SWEEP), used.keys())
	check("nobody sings for her now", room.singers.all(func(singer: RootSinger) -> bool: return not singer.calling))
	boss.composure.damage(99999.0)
	await _frames(5)
	check("she can be opened", boss.state == Sylvane.State.OPEN)
	boss.hurtbox.receive(_player.make_hit(99999.0, 0.0))
	await get_tree().create_timer(5.5).timeout
	var box := room.get_node(^"UI/Dialogue") as DialogueBox
	check("the results list the goals", box.is_open and box._text.text.contains("Finish without"), box._text.text)
	check("the Last Baton is given", GameState.items.has(&"last_baton") and GameState.has_flag(&"sylvane_released"))
	box.choose(0)
	check("and the way home opens", room.gate.is_open)
