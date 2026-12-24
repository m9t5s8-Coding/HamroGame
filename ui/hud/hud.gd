class_name Hud
extends Control
## Prototype HUD, drawn directly. Runs while paused so it can also own the pause screen.

const INK := Color(0.106, 0.133, 0.22, 0.9)
const BRONZE := UiTheme.BRONZE
const PAPER := UiTheme.PAPER
const HEALTH := Color("e4572e")
const BREATH := Color("2ea8e0")
const STAMINA := Color("f2c14e")
const COMPOSURE := UiTheme.GOLD
const SKILL_KEYS: Array[String] = ["Q", "E", "R"]

const CONTROLS := """WASD move      Mouse look      Space jump
Shift  dash, hold to sprint
Left click  attack      Hold right click  heavy
F  guard, tap just before a hit to parry
Q  Tone Thread     E  Cast Field     R  Pull Thread
Tab  change Tone      Ctrl  Loom Step
V  flask      C  talk / use      I  character
Middle click or T  lock on      Esc  pause

Testing:  1 enemy   2 slow   3 no damage
4 hit areas   5 refill   6 travel   7 level up
8 later in the day   9 rain
Backspace  restart            H  hide this"""

@export var player: Player
@export var camera_rig: CameraRig

var boss: Enemy
## Pictures and tests turn this off.
static var pause_when_unfocused := true

var _shown_health := 1.0
var _numbers: Array[Dictionary] = []
var _feed: Array[Dictionary] = []
static var _show_help := true
var _death_time := 0.0
var _notice := ""
var _notice_time := 0.0
var _title := ""
var _subtitle := ""
var _title_time := 0.0
var _fade := 1.0
var _fade_to := 0.0
var _xp_time := 0.0
var _paused_here := false


func _ready() -> void:
	EventBus.hit_landed.connect(_on_hit_landed)
	EventBus.clear_moment.connect(func() -> void: _say("Clear Moment"))
	EventBus.enemy_opened.connect(func(_enemy: Node3D) -> void: _say("Opening!"))
	EventBus.chord_formed.connect(func(chord: ChordData) -> void: _say(chord.display_name))
	EventBus.notice.connect(_say)
	EventBus.item_gained.connect(func(item: ItemData) -> void: _feed.append({"text": "+ " + item.display_name, "age": 0.0}))
	GameState.levelled_up.connect(func(level: int) -> void: _feed.append({"text": "Level %d   (I to spend points)" % level, "age": 0.0}))
	GameState.changed.connect(func() -> void: _xp_time = 4.0)


func show_title(title: String, subtitle := "") -> void:
	_title = title
	_subtitle = subtitle
	_title_time = 4.0 if title else 0.0


func fade_in() -> void:
	_fade_to = 0.0


func fade_out() -> void:
	_fade_to = 1.0
	await get_tree().create_timer(0.7).timeout


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and (_paused_here or not get_tree().paused):
		_set_paused(not _paused_here)
	elif event.is_action_pressed(&"skill_1") and _paused_here:
		SaveGame.save()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://ui/screens/title.tscn")
	elif event.is_action_pressed(&"attack") and _paused_here:
		_set_paused(false)
	elif event.is_action_pressed(&"debug_help"):
		_show_help = not _show_help
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_when_unfocused and is_inside_tree() and not get_tree().paused:
		_set_paused(true)


func _set_paused(paused: bool) -> void:
	_paused_here = paused
	get_tree().paused = paused
	if DisplayServer.get_name() != "headless":
		var free := paused or player.state == Player.State.TALK
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_shown_health = maxf(player.health.ratio(), move_toward(_shown_health, player.health.ratio(), delta * 0.6))
	_notice_time = maxf(_notice_time - delta, 0.0)
	_title_time = maxf(_title_time - delta, 0.0)
	_xp_time = maxf(_xp_time - delta, 0.0)
	_fade = move_toward(_fade, _fade_to, delta * 1.8)
	_death_time = _death_time + delta if player.state == Player.State.DEAD else 0.0
	for entry in _numbers + _feed:
		entry.age += delta
	_numbers = _numbers.filter(func(entry: Dictionary) -> bool: return entry.age < 0.8)
	_feed = _feed.filter(func(entry: Dictionary) -> bool: return entry.age < 4.0)
	queue_redraw()


func _draw() -> void:
	_draw_enemies()
	_draw_numbers()
	_draw_stamina()
	if player.state != Player.State.TALK:
		_draw_vitals()
		_draw_skills()
		_draw_prompt()
	_draw_boss()
	if not is_instance_valid(boss):
		_draw_quest()
		_draw_compass()
	_draw_feed()
	if _notice_time > 0.0:
		_text(_notice, Vector2(size.x * 0.5, size.y * 0.36), 34, Color(COMPOSURE, minf(_notice_time * 3.0, 1.0)), true)
	if _title_time > 0.0:
		var alpha := minf(minf(_title_time, 4.0 - _title_time) * 2.0, 1.0)
		_text(_title, Vector2(size.x * 0.5, size.y * 0.24), 60, Color(PAPER, alpha), true)
		_text(_subtitle, Vector2(size.x * 0.5, size.y * 0.24 + 46), 28, Color(COMPOSURE, alpha), true)
	if _show_help and boss == null and player.state != Player.State.TALK:
		_draw_help()
	_draw_debug_state()
	if _death_time > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.13, minf(_death_time, 0.75)))
		_text("The bell still rings", size * 0.5, 56, Color(PAPER, minf(_death_time, 1.0)), true)
	if _fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.12, _fade))
	if _paused_here:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.13, 0.6))
		_text("Paused", size * 0.5, 56, PAPER, true)
		_text("Click to continue      Q  save and leave" if SaveGame.enabled else "Click to continue      Q  leave", size * 0.5 + Vector2(0, 50), 26, PAPER, true)


func _draw_vitals() -> void:
	var left := Vector2(40, size.y - 118)
	_text("Lv %d" % GameState.level, left + Vector2(0, -14), 24, COMPOSURE)
	_bar(Rect2(left, Vector2(340, 24)), player.health.ratio(), HEALTH, _shown_health)
	_text("%d / %d" % [ceili(player.health.current), player.health.maximum], left + Vector2(352, 20), 22, PAPER)
	var colour := COMPOSURE if player.free_skill else BREATH
	_bar(Rect2(left + Vector2(0, 36), Vector2(260, 16)), player.breath / player.max_breath(), colour)
	if player.free_skill:
		_text("next skill free", left + Vector2(272, 51), 20, COMPOSURE)
	for i in player.tuning.flasks:
		var at := left + Vector2(10 + i * 28, 76)
		draw_circle(at, 10, INK, true, -1.0, true)
		if i < player.flasks:
			draw_circle(at, 7, STAMINA, true, -1.0, true)
	_text("V", left + Vector2(14 + player.tuning.flasks * 28, 84), 22, PAPER)
	if _xp_time > 0.0 and GameState.level < GameState.MAX_LEVEL:
		var ratio := float(GameState.xp) / StatCurves.xp_to_next(GameState.level)
		draw_rect(Rect2(0, size.y - 6, size.x, 6), INK)
		draw_rect(Rect2(0, size.y - 6, size.x * ratio, 6), COMPOSURE)


func _draw_skills() -> void:
	var skills := player.tuning.skills
	var colour := Tone.COLOURS[player.tone]
	for i in skills.size():
		var skill := skills[i]
		var centre := Vector2(size.x - 300 + i * 92, size.y - 78)
		var left := player.cooldown_left(skill)
		_slot(centre, 34, SKILL_KEYS[i], left, skill.cooldown, player.can_afford(skill.breath_cost), colour, i)
	_slot(Vector2(size.x - 392, size.y - 70), 25, "Ctrl", player.loom_cooldown_left(), player.tuning.loom_cooldown,
			player.can_afford(player.tuning.loom_cost), colour, 3)
	# The current Tone, by shape and name as well as colour.
	var badge := Vector2(size.x - 208, size.y - 166)
	draw_circle(badge, 26, INK, true, -1.0, true)
	_tone_shape(player.tone, badge, 15, colour)
	_text("Tab  " + Tone.NAMES[player.tone], badge + Vector2(36, 8), 24, PAPER)


func _slot(centre: Vector2, radius: float, key: String, left: float, total: float, affordable: bool, colour: Color, glyph: int) -> void:
	var usable := left <= 0.0 and affordable
	draw_circle(centre, radius + 6, INK, true, -1.0, true)
	draw_circle(centre, radius, Color(colour, 0.85 if usable else 0.22), true, -1.0, true)
	var ink := Color(INK, 1.0) if usable else Color(PAPER, 0.35)
	var r := radius * 0.5
	match glyph:
		0: draw_line(centre + Vector2(-r, r), centre + Vector2(r, -r), ink, 5.0, true)
		1: draw_arc(centre, r, 0, TAU, 24, ink, 5.0, true)
		2:
			draw_line(centre + Vector2(-r, 0), centre + Vector2(r, 0), ink, 4.0, true)
			draw_polyline([centre + Vector2(-r * 0.3, -r * 0.6), centre + Vector2(-r, 0), centre + Vector2(-r * 0.3, r * 0.6)], ink, 4.0, true)
		3: draw_polyline([centre + Vector2(-r, r * 0.6), centre + Vector2(0, -r * 0.6), centre + Vector2(r, r * 0.6)], ink, 4.0, true)
	if left > 0.0:
		draw_arc(centre, radius + 3, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - left / total), 40, BRONZE, 5.0, true)
		_text("%.0f" % ceilf(left), centre + Vector2(0, 9), 26, PAPER, true)
	else:
		draw_arc(centre, radius + 6, 0, TAU, 40, BRONZE, 2.5, true)
	_text(key, centre + Vector2(0, -radius - 12), 20, PAPER, true)


func _tone_shape(tone: Tone.Type, at: Vector2, r: float, colour: Color) -> void:
	match tone:
		Tone.Type.TIDE:
			draw_arc(at, r, -PI * 0.2, PI * 1.3, 24, colour, 4.0, true)
			draw_arc(at, r * 0.45, -PI * 0.2, PI * 1.3, 16, colour, 4.0, true)
		Tone.Type.VOLT:
			draw_polyline([at + Vector2(r * 0.4, -r), at + Vector2(-r * 0.5, r * 0.1), at + Vector2(r * 0.4, 0), at + Vector2(-r * 0.4, r)], colour, 5.0, true)
		Tone.Type.GALE:
			for i in 3:
				draw_arc(at + Vector2(0, (i - 1) * r * 0.7 + r * 0.6), r, -PI * 0.8, -PI * 0.2, 14, colour, 4.0, true)


func _draw_prompt() -> void:
	if player.nearby:
		var text := "C   " + player.nearby.prompt
		var width := get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var at := Vector2(size.x * 0.5, size.y * 0.7)
		draw_rect(Rect2(at.x - width * 0.5 - 18, at.y - 32, width + 36, 46), INK)
		_text(text, at, 26, PAPER, true)


func _draw_boss() -> void:
	if not is_instance_valid(boss):
		return
	var width := minf(size.x * 0.5, 820.0)
	var at := Vector2((size.x - width) * 0.5, 74)
	_text(boss.data.display_name, Vector2(size.x * 0.5, 58), 28, PAPER, true)
	_bar(Rect2(at, Vector2(width, 18)), boss.health.ratio(), HEALTH)
	for notch in Ondru.PHASES:
		draw_line(at + Vector2(width * notch, -3), at + Vector2(width * notch, 21), PAPER, 2.0)
	var open := boss.composure.is_open
	_bar(Rect2(at + Vector2(0, 26), Vector2(width, 7)), 1.0 if open else boss.composure.ratio(), Color.WHITE if open else COMPOSURE)


func _draw_quest() -> void:
	if Quests.title().is_empty():
		return
	var at := Vector2(size.x - 420, 92)
	_text(Quests.title(), at, 26, COMPOSURE)
	var font := get_theme_default_font()
	var lines := font.get_multiline_string_size(Quests.objective(), HORIZONTAL_ALIGNMENT_LEFT, 390, 22).y
	draw_multiline_string_outline(font, at + Vector2(0, 32), Quests.objective(), HORIZONTAL_ALIGNMENT_LEFT, 390, 22, 5, 8, INK)
	draw_multiline_string(font, at + Vector2(0, 32), Quests.objective(), HORIZONTAL_ALIGNMENT_LEFT, 390, 22, 5, PAPER)
	draw_rect(Rect2(at + Vector2(0, 20 + lines), Vector2(60, 2)), BRONZE)


## A strip of directions; the diamond marks the current quest step.
func _draw_compass() -> void:
	var valley := owner as Dhunvale
	if valley == null or player.state == Player.State.TALK:
		return
	var centre := Vector2(size.x * 0.5, 44)
	var half := 260.0
	draw_rect(Rect2(centre - Vector2(half, 18), Vector2(half * 2.0, 32)), Color(INK, 0.6))
	for i in 16:
		var x := _compass_x(-TAU * i / 16.0)
		if absf(x) > half:
			continue
		var at := centre + Vector2(x, 0)
		if i % 4 == 0:
			_text(["N", "E", "S", "W"][i / 4], at + Vector2(0, 8), 24, PAPER, true)
		else:
			draw_line(at - Vector2(0, 5), at + Vector2(0, 5), Color(PAPER, 0.5), 2.0)
	var goal: Variant = valley.quest_target()
	if goal is Vector3:
		var offset: Vector3 = goal - player.global_position
		var x := clampf(_compass_x(atan2(-offset.x, -offset.z)), -half, half)
		var at := centre + Vector2(x, 26)
		draw_colored_polygon([at + Vector2(0, -9), at + Vector2(8, 0), at + Vector2(0, 9), at + Vector2(-8, 0)], COMPOSURE)
		_text("%d m" % Vector2(offset.x, offset.z).length(), at + Vector2(0, 30), 18, COMPOSURE, true)
	var hour := GameState.hour
	_text("%02d:%02d" % [int(hour), int(fposmod(hour, 1.0) * 6.0) * 10], centre + Vector2(half + 44, 8), 20, PAPER, true)


func _compass_x(yaw: float) -> float:
	return -wrapf(yaw - camera_rig.yaw, -PI, PI) * 200.0


func _draw_feed() -> void:
	for i in _feed.size():
		var entry := _feed[_feed.size() - 1 - i]
		_text(entry.text, Vector2(40, size.y - 180 - i * 32), 24, Color(PAPER, minf(4.0 - entry.age, 1.0)))


func _draw_stamina() -> void:
	var ratio := player.stamina / player.max_stamina()
	if ratio >= 1.0:
		return
	var at := player.get_global_transform_interpolated().origin + Vector3.UP * 1.2
	if camera_rig.camera.is_position_behind(at):
		return
	var centre := camera_rig.camera.unproject_position(at) + Vector2(20, 0)
	draw_arc(centre, 56, -PI * 0.3, PI * 0.3, 24, INK, 9.0, true)
	draw_arc(centre, 56, PI * 0.3 - PI * 0.6 * ratio, PI * 0.3, 24, STAMINA, 5.0, true)


func _draw_enemies() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		var locked := camera_rig.lock_target == enemy
		if locked:
			var middle := enemy.hurtbox.global_position
			if not camera_rig.camera.is_position_behind(middle):
				var at := camera_rig.camera.unproject_position(middle)
				for i in 4:
					var angle := TAU * i / 4.0 + PI * 0.25
					draw_arc(at, 34, angle - 0.35, angle + 0.35, 8, PAPER, 3.0, true)
		var hurt := enemy.health.ratio() < 1.0 or enemy.composure.ratio() < 1.0
		var anchor := enemy.bar_anchor()
		if enemy.is_boss or not (locked or hurt) or camera_rig.camera.is_position_behind(anchor):
			continue
		var top := camera_rig.camera.unproject_position(anchor)
		_bar(Rect2(top + Vector2(-60, -18), Vector2(120, 10)), enemy.health.ratio(), HEALTH)
		var open := enemy.composure.is_open
		_bar(Rect2(top + Vector2(-60, -5), Vector2(120, 5)), 1.0 if open else enemy.composure.ratio(), Color.WHITE if open else COMPOSURE)
		if enemy.wet_time > 0.0:
			_tone_shape(Tone.Type.TIDE, top + Vector2(78, -8), 8, BREATH)


func _draw_numbers() -> void:
	for number in _numbers:
		var at: Vector3 = number.position + Vector3.UP * number.age * 1.4
		if camera_rig.camera.is_position_behind(at):
			continue
		var colour: Color = COMPOSURE if number.opening else PAPER
		if number.critical:
			colour = STAMINA
		colour.a = clampf((0.8 - number.age) * 4.0, 0.0, 1.0)
		_text(str(roundi(number.amount)), camera_rig.camera.unproject_position(at) + number.offset,
				38 if number.critical else 28, colour, true)


func _draw_help() -> void:
	var lines := CONTROLS.split("\n")
	var frame := Rect2(28, 28, 590, 30.0 * lines.size() + 24)
	draw_rect(frame, INK)
	draw_rect(frame, BRONZE, false, 2.0)
	for i in lines.size():
		_text(lines[i], Vector2(46, 64 + i * 30), 22, PAPER)


func _draw_debug_state() -> void:
	var tags := PackedStringArray(["%d fps" % Engine.get_frames_per_second()])
	if player.god_mode:
		tags.append("no damage")
	if GameFeel.base_time_scale < 1.0:
		tags.append("slow motion")
	if HitQuery.debug_draw:
		tags.append("hit areas")
	_text("  |  ".join(tags), Vector2(size.x - 420, 44), 22, Color(PAPER, 0.8))


func _bar(rect: Rect2, ratio: float, colour: Color, trail := 0.0) -> void:
	draw_rect(rect.grow(3), INK)
	if trail > ratio:
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * trail, rect.size.y)), Color(PAPER, 0.7))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), colour)
	if rect.size.y > 12.0:
		draw_rect(rect.grow(3), BRONZE, false, 2.0)


func _text(text: String, at: Vector2, font_size: int, colour: Color, centred := false) -> void:
	var font := get_theme_default_font()
	if centred:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(INK, colour.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _say(text: String) -> void:
	_notice = text
	_notice_time = 1.1


func _on_hit_landed(at: Vector3, amount: float, critical: bool, in_opening: bool) -> void:
	_numbers.append({"position": at, "amount": amount, "critical": critical, "opening": in_opening,
			"age": 0.0, "offset": Vector2(randf_range(-24, 24), randf_range(-10, 10))})
