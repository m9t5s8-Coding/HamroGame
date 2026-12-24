class_name PauseMenu
extends MenuScreen
## Resume, character, settings, save and leave.

signal character_wanted

var _settings: SettingsScreen


func _ready() -> void:
	super()
	_settings = SettingsScreen.new()
	add_sibling.call_deferred(_settings)
	_settings.closed.connect(func() -> void:
		visible = is_open
		if is_open:
			refresh())


func _panel_size() -> Vector2:
	return Vector2(560, 250)


func _unhandled_input(event: InputEvent) -> void:
	if not _settings.is_open:
		super(event)


func _hold_game(open: bool) -> void:
	get_tree().paused = open
	if DisplayServer.get_name() != "headless":
		var free := open or player.state == Player.State.TALK
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	_title.text = "Paused"
	_button(_body, "Continue", func() -> void: set_open(false))
	_button(_body, "Character", func() -> void:
		set_open(false)
		character_wanted.emit(), player.state in [Player.State.TALK, Player.State.DEAD])
	_button(_body, "Settings", func() -> void:
		visible = false
		_settings.set_open(true))
	_button(_body, "Save and leave" if SaveGame.enabled else "Leave", func() -> void:
		SaveGame.save()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://ui/screens/title.tscn"))
