extends Node
## Saves pictures of key moments, for checking the look without playing.
## Run: godot --path . res://tests/screenshot_tour.tscn -- /absolute/output/folder

var _out := "user://"


func _ready() -> void:
	get_tree().create_timer(50.0, true, false, true).timeout.connect(func() -> void: get_tree().quit(2))
	Hud.pause_when_unfocused = false
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1 and args[1] == "boss":
		await _boss()
	elif args.size() > 1 and args[1] == "menus":
		await _menus()
	elif args.size() > 1 and args[1] == "dungeon":
		await _dungeon()
	elif args.size() > 1 and args[1] == "moss":
		await _moss()
	elif args.size() > 1 and args[1] == "choir":
		await _choir()
	elif args.size() > 1 and args[1] == "sylvane":
		await _sylvane()
	elif args.size() > 1 and args[1] == "valley":
		await _valley()
	else:
		await _cistern()
	print("fps ", Engine.get_frames_per_second())
	get_tree().quit()


func _open(path: String) -> Arena:
	var arena: Arena = load(path).instantiate()
	add_child(arena)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return arena


func _cistern() -> void:
	var arena := _open("res://world/regions/grey_cistern.tscn") as GreyCistern
	var player := arena.player
	await _wait(1.0)
	await _shot("01_start")
	arena.hud._show_help = false
	player.global_position = Vector3(-3.6, 0.05, 7.4)
	arena.camera_rig.yaw = 0.2
	await _wait(0.8)
	await _shot("02_jorun")
	await _tap(&"interact")
	await _wait(2.6)
	await _shot("03_dialogue")
	(arena.get_node(^"UI/Dialogue") as DialogueBox).close()

	player.global_position = Vector3(0, 0.05, 4)
	player.god_mode = true
	arena.camera_rig.yaw = 0.0
	var foes: Array[Enemy] = []
	for i in 3:
		var foe := arena.spawn_enemy(Vector3((i - 1) * 2.4, 0.1, -1.5), Arena.ENEMIES[i])
		foe.set_physics_process(false)
		foe.facing = PI
		foes.append(foe)
	arena.camera_rig.lock_target = foes[1]
	await _wait(0.8)
	await _shot("04_enemies")
	Input.action_press(&"guard")
	await _wait(0.25)
	await _shot("05_guard")
	Input.action_release(&"guard")
	Input.action_press(&"heavy")
	await _wait(0.3)
	await _shot("06_heavy")
	Input.action_release(&"heavy")
	await _wait(0.6)
	for pair: Array in [["07_tide", Tone.Type.TIDE], ["08_volt", Tone.Type.VOLT], ["09_gale", Tone.Type.GALE]]:
		var field := ToneField.spawn(arena, Vector3(0, 0.0, -1.5), pair[1])
		await _wait(0.8)
		await _shot(pair[0])
		field.queue_free()
	for pair: Array in [["10_live_water", Tone.Type.TIDE, Tone.Type.VOLT], ["11_mist", Tone.Type.TIDE, Tone.Type.GALE], ["12_stormline", Tone.Type.VOLT, Tone.Type.GALE]]:
		var chord := ChordField.spawn(arena, Vector3(0, 0.0, -1.5), ChordResolver.find(pair[1], pair[2]), player)
		await _wait(1.05)
		await _shot(pair[0])
		chord.queue_free()
	foes[2].set_physics_process(true)
	await _until(func() -> bool: return foes[2].state == Reedback.State.AIM and foes[2].state_time > 0.3)
	await _shot("13_reedback_aim")
	GameState.add_xp_share(1.0)
	GameState.add_xp_share(1.0)
	for id: StringName in [&"river_clay", &"soft_copper", &"copper_ring", &"kettle_lid"]:
		GameState.add_item(id)
	GameState.toggle_charm(&"copper_ring")
	(arena.get_node(^"UI/Character") as CharacterScreen)._set_open(true)
	await RenderingServer.frame_post_draw
	await _shot("14_character")
	(arena.get_node(^"UI/Character") as CharacterScreen)._set_open(false)


func _menus() -> void:
	var valley := _open("res://world/regions/dhunvale/dhunvale.tscn") as Dhunvale
	valley.sky.run_clock = false
	GameState.hour = 10.0
	await _wait(2.5)
	await _shot("60_hint")
	for id in ItemDatabase.ITEMS.map(func(item: ItemData) -> StringName: return item.id):
		GameState.items[id] = 3
	GameState.chimes = 420
	GameState.dust = 12
	GameState.points = 6
	GameState.skill_points = 4
	GameState.learn(&"wide_warp")
	GameState.learn(&"snag")
	GameState.wear(&"verdigris_halberd")
	GameState.wear(&"kite_cloak")
	var screen := valley.get_node(^"UI/Character") as CharacterScreen
	screen.set_open(true)
	for i in 3:
		screen.show_tab(i)
		await _wait(0.3)
		await _shot("6%d_character" % (i + 1))
	screen.set_open(false)
	for mode: TradeScreen.Mode in [TradeScreen.Mode.SHOP, TradeScreen.Mode.BENCH]:
		valley.trade.open_as(mode)
		await _wait(0.3)
		await _shot("6%d_trade" % (4 + mode))
		valley.trade.set_open(false)
	valley.hud._set_paused(true)
	await _wait(0.3)
	await _shot("66_pause")
	valley.hud._menu.visible = false
	valley.hud._menu._settings.set_open(true)
	await _wait(0.3)
	await _shot("67_settings")
	valley.hud._menu._settings.tab = 4
	valley.hud._menu._settings.refresh()
	get_window().content_scale_factor = 1.3
	await _wait(0.3)
	await _shot("68_keys_large")
	get_window().content_scale_factor = 1.0
	valley.hud._menu._settings.set_open(false)
	valley.hud._set_paused(false)
	for spot: Array in [["69_bench", 6.4, -14.2, 0.0], ["70_stall", 7.0, -5.0, -0.8], ["71_chest", -120.0, -19.0, 0.6]]:
		valley.player.place_at(ValleyShape.ground(spot[1], spot[2]) + Vector3.UP * 0.1, spot[3])
		valley.camera_rig.yaw = spot[3]
		valley.camera_rig.pitch = -0.3
		valley.camera_rig.global_position = valley.player.global_position
		await _wait(0.8)
		await _shot(spot[0])
	GameState.set_flag(&"ondru_released")
	valley._ride_home()
	await _wait(6.0)
	await _shot("72_ride")
	valley.queue_free()
	await _wait(0.2)
	add_child(load("res://world/regions/ondru_chamber.tscn").instantiate())
	await _wait(1.5)
	await _shot("73_last_bell")


func _dungeon() -> void:
	var cistern := _open("res://dungeons/d01_cistern/first_bell_dungeon.tscn") as FirstBellDungeon
	var player := cistern.player
	var rig := cistern.camera_rig
	cistern.hud._show_help = false
	player.god_mode = true
	await _wait(1.0)
	for shot: Array in [["50_stair", 0.0, 16.05, 0.0, 0.0, -0.35], ["51_hall_low", 0.0, 12.05, -23.0, 0.0, -0.45], ["52_school", -16.5, 6.05, -35.5, 0.9, -0.25],
			["53_hall_high", 2.0, 12.05, -22.5, 0.1, -0.35], ["54_guard", 0.0, 12.05, -59.0, 0.0, -0.3], ["55_gallery", 6.0, 12.05, -86.0, -PI * 0.5, -0.25],
			["56_pools", 41.0, 8.05, -65.5, PI, -0.5], ["57_warden", 44.0, 8.05, -33.5, PI, -0.25], ["58_twins", 44.0, 4.05, 9.0, PI, -0.25], ["59_door", 27.0, 4.05, 18.0, PI * 0.5, -0.2]]:
		if shot[0] == "53_hall_high":
			cistern.hall_water.set_level(1, true)
		if shot[0] == "55_gallery":
			cistern.surge.time = Surge.REST + Surge.WARNING - 0.8
		player.place_at(Vector3(shot[1], shot[2], shot[3]), shot[4])
		rig.yaw = shot[4]
		rig.pitch = shot[5]
		rig.global_position = player.global_position
		await _wait(1.0 if shot[0] < "57" else 1.8)
		await _shot(shot[0])
		print(shot[0], "  ", Engine.get_frames_per_second(), " fps")


func _look(arena: Arena, at: Vector3, yaw: float, pitch: float) -> void:
	arena.player.place_at(at, yaw)
	arena.camera_rig.yaw = yaw
	arena.camera_rig.pitch = pitch
	arena.camera_rig.global_position = at


func _moss() -> void:
	var forest := _open("res://world/regions/mossgrave/mossgrave.tscn") as Mossgrave
	forest.hud._show_help = false
	forest.sky.run_clock = false
	forest.player.god_mode = true
	await _wait(2.0)
	for shot: Array in [["80_dock", 1.0, 106.0, 0.0, -0.1, 9.5], ["81_village", 5.0, 74.0, 0.3, -0.15, 10.0], ["82_square", -6.0, 56.0, -2.3, -0.2, 13.5], ["83_path", -8.0, 32.0, -0.5, 0.05, 11.0],
			["84_tree", 0.0, -9.0, 0.0, 0.15, 14.0], ["85_ramp", -58.0, -58.0, -PI * 0.5, -0.1, 14.0], ["86_ruin", -90.0, 6.0, 0.35, -0.25, 16.0], ["87_roots", 26.0, 45.0, -0.9, 0.0, 10.0],
			["88_hollow", 60.0, 66.0, PI, -0.1, 12.0], ["89_camp", 72.0, 24.0, 0.0, -0.2, 12.0], ["90_grove", 84.0, -47.0, 0.0, -0.15, 17.5], ["91_night", 4.0, 72.0, 0.3, -0.15, 22.0]]:
		GameState.hour = shot[5]
		_look(forest, forest.ground(shot[1], shot[2]) + Vector3.UP * 0.1, shot[3], shot[4])
		await _wait(1.0)
		await _shot(shot[0])
		print(shot[0], "  ", Engine.get_frames_per_second(), " fps")


func _choir() -> void:
	var choir := _open("res://dungeons/d02_choir/choir_dungeon.tscn") as ChoirDungeon
	choir.hud._show_help = false
	choir.player.god_mode = true
	await _wait(1.0)
	for shot: Array in [["A0_nave", 0.0, 0.05, 4.0, 0.0, -0.15], ["A1_hub", -2.0, 0.05, -16.0, 0.0, -0.1], ["A2_sleepers", -30.0, -2.95, -30.0, PI * 0.5, -0.3], ["A3_low_voice", -56.0, -2.95, -30.0, PI * 0.5, -0.1],
			["A4_flowers", 20.0, 0.05, -25.0, -PI * 0.5, -0.25], ["A5_cantor", 53.0, 0.05, -25.0, -PI * 0.5, -0.15], ["A6_climb", 0.0, 0.05, -40.0, -PI * 0.5, 0.1], ["A7_owl", 34.0, 7.05, -44.0, -0.9, 0.05]]:
		_look(choir, Vector3(shot[1], shot[2], shot[3]), shot[4], shot[5])
		await _wait(1.6)
		await _shot(shot[0])
		print(shot[0], "  ", Engine.get_frames_per_second(), " fps")


func _sylvane() -> void:
	var room := _open("res://dungeons/d02_choir/sylvane_chamber.tscn") as SylvaneChamber
	var boss := room.sylvane
	room.hud._show_help = false
	room.player.god_mode = true
	await _wait(1.0)
	await _shot("B0_room")
	_look(room, Vector3(1.5, 0.05, 5.0), 0.1, -0.1)
	room.begin()
	await _until(func() -> bool: return boss.state == Sylvane.State.REST_BEAT)
	for voice in 3:
		boss.begin_cue([voice] as Array[int])
		await _wait(0.6)
		if voice == 0:
			await _shot("B1_cue")
		await _until(func() -> bool: return boss.state == Sylvane.State.CONDUCT)
		await _wait([1.0, 1.0, 0.7][voice])
		await _shot("B%d_attack" % (voice + 2))
		await _wait(1.5)
	boss._begin_fermata()
	await _wait(1.0)
	await _shot("B5_fermata")
	boss.health.damage(boss.health.maximum * 0.8)
	boss.hurtbox.receive(room.player.make_hit(0.1, 0.0))
	boss.hurtbox.receive(room.player.make_hit(0.1, 0.0))
	await _wait(1.5)
	await _shot("B6_alone")
	boss.hurtbox.receive(room.player.make_hit(999.0, 0.0))
	await _wait(3.2)
	await _shot("B7_released")


func _valley() -> void:
	var valley := _open("res://world/regions/dhunvale/dhunvale.tscn") as Dhunvale
	var player := valley.player
	var rig := valley.camera_rig
	valley.hud._show_help = false
	valley.sky.run_clock = false
	player.god_mode = true
	GameState.hour = 9.5
	for shot: Array in [
			["30_square", 3.5, 7.0, 0.1, -0.2, 9.5], ["31_mill", -3.0, 5.0, 2.2, -0.2, 9.5], ["32_kite_rock", 22.0, -12.0, -0.6, 0.0, 10.0],
			["33_canal", -8.0, -46.0, 0.1, -0.2, 11.0], ["34_camp", 2.0, -50.0, 0.0, -0.25, 12.0], ["35_gate", -19.0, -121.0, 0.05, -0.1, 15.0],
			["36_from_hill", 101.0, -14.0, 1.6, -0.25, 17.6], ["37_marsh", 40.0, 78.0, 2.9, -0.25, 17.9], ["38_terraces", -64.0, 6.0, 1.3, -0.15, 8.0], ["39_night", 5.0, 9.0, 0.4, -0.2, 21.0]]:
		GameState.hour = shot[5]
		player.place_at(ValleyShape.ground(shot[1], shot[2]) + Vector3.UP * 0.1, shot[3])
		rig.yaw = shot[3]
		rig.pitch = shot[4]
		rig.global_position = player.global_position
		await _wait(1.0)
		await _shot(shot[0])
		print(shot[0], "  ", Engine.get_frames_per_second(), " fps")
	GameState.set_flag(&"ondru_released")
	GameState.set_flag(&"did:kite_given")
	GameState.hour = 10.0
	valley.sky.set_raining(true)
	player.place_at(ValleyShape.ground(-6.0, 3.0) + Vector3.UP * 0.1)
	rig.yaw = 2.6
	await _wait(3.0)
	await _shot("40_water_rain")
	print("rain  ", Engine.get_frames_per_second(), " fps")
	valley.sky.set_raining(false)
	valley.villagers["mira"]._talk()
	await _wait(3.0)
	await _shot("41_talk")
	valley.queue_free()
	await _wait(0.2)
	add_child(load("res://ui/screens/title.tscn").instantiate())
	await _wait(1.0)
	await _shot("42_title")


func _boss() -> void:
	var arena := _open("res://world/regions/ondru_chamber.tscn") as OndruChamber
	var player := arena.player
	var ondru := arena.ondru
	arena.hud._show_help = false
	player.god_mode = true
	await _wait(1.2)
	await _shot("20_chamber")
	player.global_position = Vector3(1.0, 0.05, 4.0)
	await _wait(1.3)
	await _shot("21_intro")
	await _until(func() -> bool: return ondru.state == Ondru.State.WALK)
	ondru._begin_toll()
	await _until(func() -> bool: return ondru.is_readable())
	await _wait(0.2)
	await _shot("22_toll_warning")
	await _until(func() -> bool: return ondru._tolls_struck > 0)
	await _wait(0.3)
	await _shot("23_shockwave")
	player.global_position = ondru.global_position + Vector3(0.5, 0.0, 3.6)
	ondru._begin_sweep()
	await _wait(0.7)
	await _shot("24_sweep_warning")
	await _wait(0.4)
	await _shot("25_sweep")
	ondru.composure.damage(500.0)
	await _wait(0.9)
	await _shot("26_open")
	ondru.health.damage(ondru.health.maximum * 0.5)
	ondru.hurtbox.receive(player.make_hit(0.1, 0.0))
	await _wait(2.5)
	ondru.health.damage(ondru.health.maximum * 0.3)
	ondru.hurtbox.receive(player.make_hit(0.1, 0.0))
	player.global_position = Vector3(0, 0.05, 7)
	ondru.global_position = Vector3(0, 0.05, -2)
	ondru._begin_throw()
	await _wait(1.0)
	await _shot("26b_throw")
	var bell := get_tree().get_first_node_in_group(&"bells") as Node3D
	player.global_position = bell.global_position * 0.85
	var last := Time.get_ticks_usec()
	var longest := 0
	for i in 90:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		longest = maxi(longest, now - last)
		last = now
	print("longest frame beside a bell: %.1f ms" % (longest / 1000.0))
	await _shot("27_bell")
	ondru.hurtbox.receive(player.make_hit(999.0, 0.0))
	await _wait(3.0)
	await _shot("28_released")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(condition: Callable) -> void:
	for i in 600:
		await get_tree().process_frame
		if condition.call():
			return


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, label])
