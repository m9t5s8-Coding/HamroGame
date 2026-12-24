class_name CharacterScreen
extends MenuScreen
## Three tabs: attributes, equipment and the talent tree.

const EXPLAIN: Dictionary[StringName, String] = {
	&"vigor": "Health",
	&"might": "Weapon and Composure damage",
	&"attunement": "Skill damage",
	&"breath": "Breath and its recovery",
	&"resolve": "Defence and stamina",
}

var tab := 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"character"):
		if is_open:
			set_open(false)
		elif not get_tree().paused and player.state not in [Player.State.TALK, Player.State.DEAD]:
			set_open(true)
		else:
			return
		get_viewport().set_input_as_handled()
	else:
		super(event)


func set_open(open: bool) -> void:
	super(open)
	if not open:
		SaveGame.save()


func show_tab(index: int) -> void:
	tab = index
	refresh()


func _fill() -> void:
	var need := StatCurves.xp_to_next(GameState.level)
	var xp := "highest level for now" if GameState.level >= GameState.MAX_LEVEL else "%d / %d XP" % [GameState.xp, need]
	_title.text = "Level %d Weaver    %s    Health %d    Power %d    Defence %d    %d chimes    %d dust" % [
		GameState.level, xp, GameState.max_health(), GameState.power(), GameState.defence(), GameState.chimes, GameState.dust]
	_show_tabs(["Self  (%d)" % GameState.points, "Gear", "Threads  (%d)" % GameState.skill_points], tab, show_tab)
	match tab:
		0: _fill_self()
		1: _fill_gear()
		2: _fill_tree()


func _fill_self() -> void:
	_label(_body, "%d points to spend" % GameState.points, UiTheme.GOLD)
	for attribute in GameState.ATTRIBUTES:
		var text := "+  %s  %d     %s" % [attribute.capitalize(), GameState.attributes[attribute], EXPLAIN[attribute]]
		if GameState.points > 0:
			text += "     " + _preview(attribute)
		_button(_body, text, func() -> void:
			GameState.spend_point(attribute)
			refresh(true), GameState.points <= 0)
	_button(_body, "Take all points back (free)", func() -> void:
		GameState.respec()
		refresh())


## What one more point would do.
func _preview(attribute: StringName) -> String:
	var gain := StatCurves.soft_cap(GameState.attributes[attribute] + 1) - StatCurves.soft_cap(GameState.attributes[attribute])
	if attribute == &"vigor":
		return "next: +%d health" % roundi(StatCurves.health(GameState.level) * gain * 0.01)
	return "next: +%.1f%%" % gain


func _fill_gear() -> void:
	var sections: Array[Array] = [
		[ItemData.Kind.WEAPON, "Instrument", ""], [ItemData.Kind.CLOAK, "Cloak", ""],
		[ItemData.Kind.CHARM, "Charms      %d of %d worn" % [GameState.charms.size(), GameState.CHARM_SLOTS], "None yet. Enemies sometimes drop them."],
		[ItemData.Kind.RELIC, "Relics      %d of %d worn" % [GameState.relics.size(), GameState.RELIC_SLOTS], "None yet. Look for chests."],
		[ItemData.Kind.MATERIAL, "Materials", "None yet."]]
	for section in sections:
		_label(_body, section[1], UiTheme.GOLD)
		var found := false
		for id in GameState.items:
			var item := ItemDatabase.get_item(id)
			if item.kind != section[0]:
				continue
			found = true
			if item.kind == ItemData.Kind.MATERIAL:
				_label(_body, "%s  x%d" % [item.display_name, GameState.items[id]])
				continue
			var plus := "  +%d" % GameState.plus(id) if GameState.plus(id) else ""
			_button(_body, "%s  %s%s%s\n     %s" % ["[worn]" if GameState.is_worn(id) else "[wear]", item.display_name, plus,
					_compare(item), item.description], func() -> void:
				if not GameState.wear(id):
					Sfx.ui(&"ui_no")
				refresh(true))
		if not found:
			_label(_body, section[2])


func _compare(item: ItemData) -> String:
	if GameState.is_worn(item.id):
		return ""
	if item.kind == ItemData.Kind.WEAPON:
		return "     Power %d -> %d" % [GameState.power(), GameState.power() / GameState.strength_of(GameState.weapon) * GameState.strength_of(item.id)]
	if item.kind == ItemData.Kind.CLOAK:
		return "     Defence %d -> %d" % [GameState.defence(), GameState.defence() / GameState.strength_of(GameState.cloak) * GameState.strength_of(item.id)]
	return ""


func _fill_tree() -> void:
	_label(_body, "%d thread points. Each one needs the thread above it." % GameState.skill_points, UiTheme.GOLD)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 18)
	_body.add_child(columns)
	for branch in TalentTree.BRANCHES.size():
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override(&"separation", 4)
		columns.add_child(column)
		_label(column, TalentTree.BRANCHES[branch], UiTheme.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for id in TalentTree.NODES:
			var node := TalentTree.NODES[id]
			if node[0] != branch:
				continue
			var known := GameState.talents.has(id)
			var before := TalentTree.needs(id)
			var open := not known and (before == &"" or GameState.talents.has(before))
			if node[1] > 0:
				var thread := ColorRect.new()
				thread.color = UiTheme.GOLD if known else Color(UiTheme.PAPER, 0.25)
				thread.custom_minimum_size = Vector2(4, 16)
				thread.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				column.add_child(thread)
			var button := _button(column, "%s   %s\n%s" % [node[2], "woven" if known else "cost %d" % node[3], node[6]], func() -> void:
				if not GameState.learn(id):
					Sfx.ui(&"ui_no")
				refresh(true), not open and not known)
			button.custom_minimum_size.y = 112
			button.add_theme_font_size_override(&"font_size", 21)
			if known:
				button.add_theme_stylebox_override(&"normal", UiTheme.box(Color(UiTheme.GOLD, 0.16), UiTheme.GOLD, 2, 8))
	_button(_body, "Unpick every thread (free)", func() -> void:
		GameState.unlearn_all()
		refresh())
