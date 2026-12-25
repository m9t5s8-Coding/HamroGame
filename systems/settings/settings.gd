extends Node
## Player options: difficulty, sound, picture, camera, accessibility and key bindings.
## Nothing is read from or written to disk until the title screen calls load_file(),
## so tests always run with the defaults.

signal changed

const FILE := "user://settings.cfg"
const BUSES: Array[String] = ["Music", "SFX", "Ambience"]
const DEFAULTS: Dictionary[String, Variant] = {
	"difficulty": 1, "auto_parry": false, "guard_toggle": false, "game_speed": 1.0, "hints": true,
	"captions": false, "warning_colour": 0, "ui_scale": 1.0, "shake": 1.0,
	"look_speed": 1.0, "invert_y": false,
	"volume_master": 0.8, "volume_music": 0.7, "volume_sfx": 1.0, "volume_ambience": 0.8,
	"fullscreen": false, "vsync": true, "render_scale": 1.0,
}
const DAMAGE_TAKEN: Array[float] = [0.5, 1.0, 1.35]
const WARNING_COLOURS: Array[Color] = [Color("ff2e7e"), Color("ffe600"), Color("ffffff")]
## Actions that can be given another key, with the names shown to the player.
const ACTIONS: Dictionary[StringName, String] = {
	&"move_forward": "Forward", &"move_back": "Back", &"move_left": "Left", &"move_right": "Right",
	&"jump": "Jump", &"dash": "Dash / sprint", &"attack": "Attack", &"heavy": "Heavy attack", &"guard": "Guard / parry",
	&"skill_1": "Tone Thread", &"skill_2": "Cast Field", &"skill_3": "Pull Thread", &"loom_step": "Loom Step",
	&"swap_tone": "Change Tone", &"flask": "Flask", &"interact": "Talk / use", &"character": "Character", &"lock_on": "Lock on", &"walk": "Walk quietly",
}

var values: Dictionary[String, Variant] = {}
## action: {"mouse": bool, "code": int}
var bindings: Dictionary[StringName, Dictionary] = {}
var _on_disk := false


func _enter_tree() -> void:
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	# Several music layers and a fight at once must not distort.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	values.assign(DEFAULTS)
	_apply()


func num(key: String) -> float:
	return float(values[key])


func on(key: String) -> bool:
	return bool(values[key])


func put(key: String, value: Variant) -> void:
	values[key] = value
	_apply()
	_apply_window(key)
	save_file()
	changed.emit()


func warning_colour() -> Color:
	return WARNING_COLOURS[int(values.warning_colour)]


func damage_taken() -> float:
	return DAMAGE_TAKEN[int(values.difficulty)]


func reset_all() -> void:
	values.assign(DEFAULTS)
	bindings.clear()
	_apply()
	_apply_window()
	save_file()
	changed.emit()


# --- Keys -------------------------------------------------------------------

## Gives an action a new key or mouse button. If another action used it, the two swap.
func bind(action: StringName, event: InputEvent) -> void:
	var fresh := _describe(event)
	if fresh.is_empty():
		return
	var old := _binding_of(action)
	for other in ACTIONS:
		if other != action and _binding_of(other) == fresh:
			bindings[other] = old
	bindings[action] = fresh
	_apply()
	save_file()
	changed.emit()


func _binding_of(action: StringName) -> Dictionary:
	for event in InputMap.action_get_events(action):
		var found := _describe(event)
		if found:
			return found
	return {}


func _describe(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"mouse": false, "code": int(event.physical_keycode if event.physical_keycode else event.keycode)}
	if event is InputEventMouseButton:
		return {"mouse": true, "code": int(event.button_index)}
	return {}


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(num("volume_master"), 0.0001)))
	for bus in BUSES:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(num("volume_" + bus.to_lower()), 0.0001)))
	TelegraphDisc.set_colour(WARNING_COLOURS[int(values.warning_colour)])
	InputMap.load_from_project_settings()
	for action in bindings:
		for event in InputMap.action_get_events(action):
			if not _describe(event).is_empty():
				InputMap.action_erase_event(action, event)
		var made: InputEvent
		if bindings[action].mouse:
			made = InputEventMouseButton.new()
			made.button_index = int(bindings[action].code)
		else:
			made = InputEventKey.new()
			made.physical_keycode = int(bindings[action].code)
		InputMap.action_add_event(action, made)


## key limits this to what that option affects; empty applies everything.
func _apply_window(key := "") -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var window := get_tree().root
	if key in ["", "fullscreen"]:
		window.mode = Window.MODE_FULLSCREEN if on("fullscreen") else Window.MODE_WINDOWED
	if key in ["", "vsync"]:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on("vsync") else DisplayServer.VSYNC_DISABLED)
	if key in ["", "render_scale"]:
		window.scaling_3d_scale = num("render_scale")
	if key in ["", "ui_scale"]:
		window.content_scale_factor = num("ui_scale")


# --- Disk -------------------------------------------------------------------

func load_file() -> void:
	if _on_disk:
		return
	_on_disk = true
	var file := ConfigFile.new()
	if file.load(FILE) == OK:
		for key in DEFAULTS:
			var found: Variant = file.get_value("options", key, DEFAULTS[key])
			if typeof(found) == typeof(DEFAULTS[key]):
				values[key] = found
		values.difficulty = clampi(values.difficulty, 0, DAMAGE_TAKEN.size() - 1)
		values.warning_colour = clampi(values.warning_colour, 0, WARNING_COLOURS.size() - 1)
		for action in ACTIONS:
			var found: Variant = file.get_value("keys", action, {})
			if found is Dictionary and found.has("mouse") and found.has("code"):
				bindings[action] = found
	_apply()
	_apply_window()
	changed.emit()


func save_file() -> void:
	if not _on_disk:
		return
	var file := ConfigFile.new()
	for key in values:
		file.set_value("options", key, values[key])
	for action in bindings:
		file.set_value("keys", action, bindings[action])
	file.save(FILE)
