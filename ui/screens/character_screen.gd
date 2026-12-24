class_name CharacterScreen
extends Control
## Attributes on the left, items and charms on the right. Pauses the game while open.

const EXPLAIN: Dictionary[StringName, String] = {
	&"vigor": "Health",
	&"might": "Weapon and Composure damage",
	&"attunement": "Skill damage",
	&"breath": "Breath and its recovery",
	&"resolve": "Defence and stamina",
}

@export var player: Player

var is_open := false

var _summary: Label
var _attributes: VBoxContainer
var _items: VBoxContainer
var _hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiTheme.build()
	visible = false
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
	column.add_theme_constant_override(&"separation", 18)
	panel.add_child(column)
	_summary = Label.new()
	_summary.add_theme_color_override(&"font_color", UiTheme.GOLD)
	column.add_child(_summary)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override(&"separation", 50)
	column.add_child(halves)
	_attributes = VBoxContainer.new()
	_attributes.custom_minimum_size = Vector2(560, 380)
	halves.add_child(_attributes)
	_items = VBoxContainer.new()
	_items.custom_minimum_size = Vector2(600, 380)
	halves.add_child(_items)
	_hint = Label.new()
	_hint.text = "I or Esc  close"
	_hint.modulate.a = 0.7
	column.add_child(_hint)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"character"):
		if is_open:
			_set_open(false)
		elif not get_tree().paused and player.state not in [Player.State.TALK, Player.State.DEAD]:
			_set_open(true)
	elif is_open and event.is_action_pressed(&"pause"):
		_set_open(false)
	else:
		return
	get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	is_open = open
	visible = open
	get_tree().paused = open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		refresh()


func refresh(focus_row := 0) -> void:
	var need := StatCurves.xp_to_next(GameState.level)
	var xp := "highest level for now" if GameState.level >= GameState.MAX_LEVEL else "%d / %d XP" % [GameState.xp, need]
	_summary.text = "Level %d Weaver      %s      Health %d      Power %d      Defence %d" % [
		GameState.level, xp, GameState.max_health(), GameState.power(), GameState.defence()]
	_empty(_attributes)
	_empty(_items)

	_label(_attributes, "Attributes      %d points to spend" % GameState.points, UiTheme.GOLD)
	var row := 0
	var first: Button = null
	for attribute in GameState.ATTRIBUTES:
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "+  %s  %d     %s" % [attribute.capitalize(), GameState.attributes[attribute], EXPLAIN[attribute]]
		button.disabled = GameState.points <= 0
		button.pressed.connect(_spend.bind(attribute, row))
		_attributes.add_child(button)
		if row == focus_row and not button.disabled:
			first = button
		row += 1
	var reset := Button.new()
	reset.text = "Take all points back (free)"
	reset.alignment = HORIZONTAL_ALIGNMENT_LEFT
	reset.pressed.connect(func() -> void:
		GameState.respec()
		refresh())
	_attributes.add_child(reset)

	_label(_items, "Charms      %d of %d worn" % [GameState.charms.size(), GameState.CHARM_SLOTS], UiTheme.GOLD)
	_list_items(ItemData.Kind.CHARM, "None yet. Enemies sometimes drop them.")
	_label(_items, "Materials      crafting comes later", UiTheme.GOLD)
	_list_items(ItemData.Kind.MATERIAL, "None yet.")
	(first if first else reset).grab_focus()


func _list_items(kind: ItemData.Kind, empty_text: String) -> void:
	var found := false
	for id in GameState.items:
		var item := ItemDatabase.get_item(id)
		if item.kind != kind:
			continue
		found = true
		if kind == ItemData.Kind.CHARM:
			var button := Button.new()
			button.text = "%s  %s\n     %s" % ["[worn]" if GameState.has_charm(id) else "[wear]", item.display_name, item.description]
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.add_theme_font_size_override(&"font_size", 22)
			button.pressed.connect(func() -> void:
				if not GameState.toggle_charm(id):
					Sfx.play(&"clang", player.global_position, -10.0)
				refresh())
			_items.add_child(button)
		else:
			_label(_items, "%s  x%d" % [item.display_name, GameState.items[id]])
	if not found:
		_label(_items, empty_text)


func _spend(attribute: StringName, row: int) -> void:
	GameState.spend_point(attribute)
	refresh(row)


func _label(parent: Node, text: String, colour := UiTheme.PAPER) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", colour)
	parent.add_child(label)


func _empty(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
