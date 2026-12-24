class_name MenuScreen
extends Control
## Base for full-screen menus: shade, panel, scrolling body, keyboard focus and pausing.
## Subclasses fill the body in _fill(), using the helpers at the bottom.

signal closed

@export var player: Player

var is_open := false
var heading := ""

var _title: Label
var _tabs: HBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiTheme.build()
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.07, 0.13, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	panel.add_child(column)
	_title = Label.new()
	_title.add_theme_color_override(&"font_color", UiTheme.GOLD)
	column.add_child(_title)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override(&"separation", 10)
	column.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = _panel_size()
	column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override(&"separation", 6)
	_scroll.add_child(_body)
	_hint = Label.new()
	_hint.modulate.a = 0.7
	column.add_child(_hint)


func _panel_size() -> Vector2:
	return Vector2(1120, 480)


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed(&"pause"):
		set_open(false)
		get_viewport().set_input_as_handled()


func set_open(open: bool) -> void:
	if is_open == open:
		return
	is_open = open
	visible = open
	_hold_game(open)
	if open:
		refresh()
	else:
		closed.emit()


## Screens opened on top of another menu leave the game's pause alone.
func _hold_game(open: bool) -> void:
	get_tree().paused = open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


## Rebuilds the contents and puts the focus back where it was.
func refresh(keep_focus := false) -> void:
	var before := _focused_index() if keep_focus else 0
	var scrolled := _scroll.scroll_vertical if keep_focus else 0
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_title.text = heading
	_hint.text = "%s  close" % InputLabel.of(&"pause")
	_fill()
	var controls := _focusable()
	for i in controls.size():
		var pick: Control = controls[(before + i) % controls.size()]
		if not (pick is Button and pick.disabled):
			pick.grab_focus()
			break
	_scroll.set_deferred(&"scroll_vertical", scrolled)


func _fill() -> void:
	pass


func _focusable() -> Array[Node]:
	return _body.find_children("*", "Control", true, false).filter(func(node: Control) -> bool: return node.focus_mode == Control.FOCUS_ALL)


func _focused_index() -> int:
	return maxi(_focusable().find(get_viewport().gui_get_focus_owner()), 0)


# --- Helpers ----------------------------------------------------------------

func _show_tabs(names: Array[String], current: int, choose: Callable) -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for i in names.size():
		var button := Button.new()
		button.text = names[i]
		button.custom_minimum_size.x = 150
		if i == current:
			button.add_theme_stylebox_override(&"normal", UiTheme.box(Color(UiTheme.BRONZE, 0.35), UiTheme.BRONZE, 2, 8))
		button.pressed.connect(choose.bind(i))
		_tabs.add_child(button)


func _label(parent: Node, text: String, colour := UiTheme.PAPER, wrap := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", colour)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.pressed.connect(func() -> void:
		Sfx.ui(&"ui_ok")
		action.call())
	button.focus_entered.connect(func() -> void: Sfx.ui(&"ui_move"))
	parent.add_child(button)
	return button
