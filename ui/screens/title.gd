extends Node3D
## Title screen over a live view of Tolli as the player last left it.

const VALLEY := "res://world/regions/dhunvale/dhunvale.tscn"

var _camera: Camera3D
var _angle := 0.6
var _new_button: Button
var _shade: ColorRect
var _leaving := false
var _settings: SettingsScreen


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	Engine.time_scale = 1.0
	SaveGame.enabled = false
	Settings.load_file()
	Music.play(&"valley", 1)
	GameState.reset()
	Quests.reset()
	var has_save := SaveGame.exists() and SaveGame.load_game()
	if not has_save:
		GameState.hour = 17.6
	add_child(ValleyTerrain.new())
	add_child(Tolli.new())
	var sky := WorldSky.new()
	sky.run_clock = false
	add_child(sky)
	(get_child(0) as ValleyTerrain).set_canal_running(GameState.has_flag(&"ondru_released"))
	_camera = Camera3D.new()
	_camera.fov = 55.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	_build_menu(has_save)


func _process(delta: float) -> void:
	_angle += delta * 0.025
	_camera.position = Vector3(sin(_angle) * 48.0, ValleyShape.VILLAGE_HEIGHT + 15.0, cos(_angle) * 48.0)
	_camera.position.y = maxf(_camera.position.y, ValleyShape.height(_camera.position.x, _camera.position.z) + 6.0)
	_camera.look_at(Vector3(0, ValleyShape.VILLAGE_HEIGHT + 4.0, 0))


func _build_menu(has_save: bool) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var column := VBoxContainer.new()
	column.theme = UiTheme.build()
	column.position = Vector2(110, 190)
	column.custom_minimum_size.x = 420
	column.add_theme_constant_override(&"separation", 14)
	layer.add_child(column)
	var title := Label.new()
	title.text = "Bellwake"
	title.add_theme_font_size_override(&"font_size", 96)
	title.add_theme_color_override(&"font_outline_color", UiTheme.INK)
	title.add_theme_constant_override(&"outline_size", 14)
	column.add_child(title)
	var first: Button = null
	if has_save:
		first = _button(column, "Continue      level %d" % GameState.level, _continue)
	_new_button = _button(column, "New game", _new_game.bind(has_save))
	_button(column, "Settings", func() -> void: _settings.set_open(true))
	_button(column, "Quit", func() -> void: get_tree().quit())
	(first if first else _new_button).grab_focus()
	_settings = SettingsScreen.new()
	layer.add_child(_settings)
	_settings.closed.connect(func() -> void: (first if first else _new_button).grab_focus())
	_shade = ColorRect.new()
	_shade.color = Color(0.05, 0.08, 0.12, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_shade)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", 32)
	button.add_theme_stylebox_override(&"normal", UiTheme.box(Color(UiTheme.INK, 0.75), Color.TRANSPARENT, 2, 12))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	InputLabel.notice(event)


func _continue() -> void:
	_enter()


func _new_game(has_save: bool) -> void:
	if has_save and not _new_button.has_meta(&"sure"):
		_new_button.set_meta(&"sure", true)
		_new_button.text = "Erase the old game? Press again"
		return
	GameState.reset()
	Quests.reset()
	_enter()


func _enter() -> void:
	if _leaving:
		return
	_leaving = true
	SaveGame.enabled = true
	Sfx.play(&"toll", _camera.global_position, 0.0)
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.6)
	await tween.finished
	get_tree().change_scene_to_file(VALLEY)
