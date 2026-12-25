class_name TradeScreen
extends MenuScreen
## Tam's stall and the bench by the hall. One screen, two stocks.

enum Mode { SHOP, BENCH }

var mode := Mode.SHOP


func open_as(which: Mode) -> void:
	mode = which
	set_open(true)


func set_open(open: bool) -> void:
	super(open)
	if not open:
		SaveGame.save()


func _fill() -> void:
	_title.text = "%s      %d chimes      %d Bronze Dust" % [_seller() + "'s stall" if mode == Mode.SHOP else "The re-tuning bench", GameState.chimes, GameState.dust]
	if mode == Mode.SHOP:
		_fill_shop()
	else:
		_fill_bench()


func _fill_shop() -> void:
	_label(_body, "For sale", UiTheme.GOLD)
	for id in Recipes.stock():
		var item := ItemDatabase.get_item(id)
		var owned := GameState.items.has(id)
		_offer("%s      %s" % [item.display_name, "yours" if owned else "%d chimes" % item.price], item.description,
				Recipes.buy.bind(id), owned or GameState.chimes < item.price)
	_label(_body, _seller() + " buys", UiTheme.GOLD)
	var any := false
	for id: StringName in GameState.items.keys():
		var item := ItemDatabase.get_item(id)
		if item.kind == ItemData.Kind.MATERIAL:
			any = true
			_offer("Sell one %s  (you have %d)      %d chimes" % [item.display_name, GameState.items[id], item.price], "", Recipes.sell.bind(id), false)
	if not any:
		_label(_body, "Nothing to sell. Bring something back.")


static func _seller() -> String:
	return "Nettle" if GameState.region == &"mossgrave" else "Tam"


func _fill_bench() -> void:
	_label(_body, "Improve      this never fails", UiTheme.GOLD)
	_upgrade(&"flask", "Flasks  (%d)" % player.max_flasks(), "One more flask.", Recipes.MAX_FLASK)
	for id in GameState.items:
		var item := ItemDatabase.get_item(id)
		if item.kind in [ItemData.Kind.WEAPON, ItemData.Kind.CLOAK]:
			_upgrade(id, item.display_name, "+7% " + ("Power" if item.kind == ItemData.Kind.WEAPON else "Defence"), Recipes.MAX_PLUS)
	_label(_body, "Make", UiTheme.GOLD)
	for id in Recipes.MAKE:
		var item := ItemDatabase.get_item(id)
		var cost := {"materials": Recipes.MAKE[id][0], "chimes": Recipes.MAKE[id][1]}
		var owned := GameState.items.has(id)
		_offer("%s      %s" % [item.display_name, "yours" if owned else _price(cost)], item.description, Recipes.make.bind(id), owned or not Recipes.can_pay(cost))


func _upgrade(id: StringName, label: String, gain: String, limit: int) -> void:
	var step := GameState.plus(id)
	if step >= limit:
		_offer("%s  +%d      finished" % [label, step], "", Callable(), true)
		return
	var cost := Recipes.upgrade_cost(id)
	_offer("%s  +%d -> +%d      %s" % [label, step, step + 1, _price(cost)], gain, Recipes.improve.bind(id), not Recipes.can_pay(cost))


func _offer(text: String, detail: String, action: Callable, disabled: bool) -> void:
	_button(_body, text + ("\n     " + detail if detail else ""), func() -> void:
		if action.call():
			Sfx.ui(&"coin" if mode == Mode.SHOP else &"craft")
			player.refill_flasks()
		refresh(true), disabled)


func _price(cost: Dictionary) -> String:
	var parts: Array[String] = ["%d chimes" % cost.chimes]
	if cost.get("dust", 0):
		parts.append("%d dust" % cost.dust)
	for id: StringName in cost.materials:
		parts.append("%s %d/%d" % [ItemDatabase.get_item(id).display_name, GameState.items.get(id, 0), cost.materials[id]])
	return ",  ".join(parts)
