class_name DialogueBox
extends Control
## Shows a conversation from JSON. Text types out; choices use number keys, mouse or pad.

const TYPE_SPEED := 55.0

@export var player: Player

var is_open := false

var _script: Dictionary = {}
var _choices: Array = []
var _shown := 0.0
var _panel: PanelContainer
var _name: Label
var _text: Label
var _list: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.dialogue_requested.connect(open)
	theme = UiTheme.build()
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.custom_minimum_size = Vector2(980, 0)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_top = -40
	_panel.offset_bottom = -40
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	_panel.add_child(column)
	_name = Label.new()
	_name.add_theme_color_override(&"font_color", UiTheme.GOLD)
	column.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(930, 96)
	column.add_child(_text)
	_list = VBoxContainer.new()
	column.add_child(_list)
	_panel.visible = false


func open(source: Variant) -> void:
	if is_open:
		return
	var parsed: Variant = source if source is Dictionary else JSON.parse_string(FileAccess.get_file_as_string(source))
	if parsed is not Dictionary:
		push_error("Bad dialogue: %s" % source)
		return
	_script = parsed
	is_open = true
	_panel.visible = true
	_name.text = _script.speaker
	player.set_talking(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for option: Dictionary in _script.start:
		if not option.has("if") or Quests.check(option["if"]):
			_go(option.go)
			return


func close() -> void:
	is_open = false
	_panel.visible = false
	player.set_talking(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func choose(index: int) -> void:
	if index >= _choices.size():
		return
	var choice: Dictionary = _choices[index]
	if choice.has("go"):
		_go(choice.go)
		return
	close()
	_act(choice.get("do", ""))


## Several actions can be joined with semicolons.
func _act(actions: String) -> void:
	for action in actions.split(";", false):
		EventBus.dialogue_action.emit(action)


func _go(id: String) -> void:
	var node: Dictionary = _script.nodes[id]
	_text.text = node.text
	_text.visible_characters = 0
	_shown = 0.0
	_choices = node.choices
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for i in _choices.size():
		var button := Button.new()
		button.text = "%d.  %s" % [i + 1, _choices[i].text]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(choose.bind(i))
		_list.add_child(button)
	(_list.get_child(0) as Button).grab_focus()
	_act(node.get("do", ""))


func _process(delta: float) -> void:
	if is_open and _text.visible_characters >= 0:
		_shown += delta * TYPE_SPEED
		_text.visible_characters = int(_shown) if _shown < _text.text.length() else -1


func _input(event: InputEvent) -> void:
	if not is_open or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < 9:
			choose(number)
			get_viewport().set_input_as_handled()
