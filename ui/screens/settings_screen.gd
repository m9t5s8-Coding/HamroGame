class_name SettingsScreen
extends MenuScreen
## Every option from GameDesign/16, in five tabs. Opens over the title or the pause menu.

const TABS: Array[String] = ["Play", "Sound", "Picture", "Camera", "Keys"]
## key, label, choices as [value, text] pairs
const OPTIONS: Array[Array] = [
	[["difficulty", "Difficulty", [[0, "Story: half damage, easier parries"], [1, "Ringer: as designed"], [2, "Hard: more damage"]]],
		["auto_parry", "Guarding always parries", [[false, "No"], [true, "Yes"]]],
		["guard_toggle", "Guard key", [[false, "Hold"], [true, "Press to switch"]]],
		["game_speed", "Game speed", [[0.7, "70%"], [0.8, "80%"], [0.9, "90%"], [1.0, "100%"]]],
		["hints", "Tutorial hints", [[true, "On"], [false, "Off"]]],
		["captions", "Captions for warning sounds", [[false, "Off"], [true, "On"]]],
		["warning_colour", "Enemy warning colour", [[0, "Magenta"], [1, "Yellow"], [2, "White"]]]],
	[["volume_master", "Everything", []], ["volume_music", "Music", []], ["volume_sfx", "Effects", []], ["volume_ambience", "Weather and water", []]],
	[["fullscreen", "Full screen", [[false, "No"], [true, "Yes"]]], ["vsync", "V-sync", [[true, "On"], [false, "Off"]]],
		["render_scale", "3D resolution", [[0.5, "50%"], [0.67, "67%"], [0.8, "80%"], [1.0, "100%"]]],
		["ui_scale", "Text and menu size", [[1.0, "100%"], [1.15, "115%"], [1.3, "130%"]]]],
	[["look_speed", "Look speed", [[0.4, "40%"], [0.7, "70%"], [1.0, "100%"], [1.4, "140%"], [2.0, "200%"]]],
		["invert_y", "Invert up and down", [[false, "No"], [true, "Yes"]]],
		["shake", "Screen shake", [[0.0, "Off"], [0.5, "Half"], [1.0, "Full"]]]],
]

var tab := 0
## The action waiting for a new key.
var listening: StringName = &""


func _hold_game(_open: bool) -> void:
	pass


func _fill() -> void:
	_title.text = "Settings"
	_show_tabs(TABS, tab, func(i: int) -> void:
		tab = i
		listening = &""
		refresh())
	if tab == 4:
		_fill_keys()
	else:
		for option: Array in OPTIONS[tab]:
			if option[2].is_empty():
				_slider(option[0], option[1])
			else:
				_choice(option[0], option[1], option[2])
	_button(_body, "Put everything back to normal", func() -> void:
		Settings.reset_all()
		refresh())


func _choice(key: String, label: String, choices: Array) -> void:
	var current := 0
	for i in choices.size():
		if is_equal_approx(float(choices[i][0]), Settings.num(key)):
			current = i
	_button(_body, "%s      <  %s  >" % [label, choices[current][1]], func() -> void:
		Settings.put(key, choices[(current + 1) % choices.size()][0])
		refresh(true))


func _slider(key: String, label: String) -> void:
	var row := HBoxContainer.new()
	_body.add_child(row)
	_label(row, label).custom_minimum_size.x = 340
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.num(key)
	slider.custom_minimum_size = Vector2(500, 44)
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)
	var number := _label(row, "%d%%" % roundi(slider.value * 100))
	slider.value_changed.connect(func(value: float) -> void:
		Settings.put(key, value)
		number.text = "%d%%" % roundi(value * 100)
		Sfx.ui(&"ui_move"))


func _fill_keys() -> void:
	_label(_body, "Choose an action, then press its new key or mouse button. Controller buttons stay as they are.", UiTheme.GOLD, true)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	_body.add_child(grid)
	for action in Settings.ACTIONS:
		var key := "press a key" if action == listening else InputLabel.describe(_key_event(action))
		_button(grid, "%s      %s" % [Settings.ACTIONS[action], key], func() -> void:
			listening = action
			refresh(true)).custom_minimum_size.x = 530


func _key_event(action: StringName) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			return event
	return null


func _input(event: InputEvent) -> void:
	if not is_open or listening == &"" or not (event is InputEventKey or event is InputEventMouseButton) or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		Settings.bind(listening, event)
	listening = &""
	refresh(true)
	get_viewport().set_input_as_handled()
