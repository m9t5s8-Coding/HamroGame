class_name Recipes
## What Tam sells, what Jorun's bench can make, and what improving gear costs.

const MAX_PLUS := 4
const MAX_FLASK := 2
const STOCK: Array[StringName] = [&"reed_staff", &"mill_hammer", &"reed_cloak", &"blue_bead"]
const STOCK_KAATHU: Array[StringName] = [&"amber_mallet", &"ember_shawl"]
## result: materials, chimes
const MAKE: Dictionary[StringName, Array] = {
	&"verdigris_halberd": [{&"verdigris_plate": 1, &"soft_copper": 3}, 80],
	&"warden_mantle": [{&"verdigris_plate": 1, &"marsh_reed": 3}, 80],
	&"wet_boots": [{&"marsh_reed": 4, &"river_clay": 3}, 60],
	&"mill_token": [{&"soft_copper": 3}, 40],
	&"held_breath": [{&"spindle_silk": 4, &"resin": 3}, 120],
}


static func stock() -> Array[StringName]:
	return STOCK_KAATHU if GameState.region == &"mossgrave" else STOCK


## Dictionary with chimes, dust and materials for the next step of an item, or of the flask.
static func upgrade_cost(id: StringName) -> Dictionary:
	var step := GameState.plus(id)
	if id == &"flask":
		return {"chimes": 60 + 60 * step, "dust": 0, "materials": {&"river_clay": 3 + 2 * step}}
	if step >= 2:
		# The last two steps need what only the forest has.
		var wood: StringName = &"amberwood" if ItemDatabase.get_item(id).kind == ItemData.Kind.WEAPON else &"resin"
		return {"chimes": 100 + 60 * step, "dust": 4 * step, "materials": {wood: step, &"spindle_silk": step - 1}}
	var material: StringName = &"soft_copper" if ItemDatabase.get_item(id).kind == ItemData.Kind.WEAPON else &"marsh_reed"
	return {"chimes": 50 + 50 * step, "dust": 3 + 3 * step, "materials": {material: 1 + step}}


static func can_pay(cost: Dictionary) -> bool:
	if GameState.chimes < int(cost.get("chimes", 0)) or GameState.dust < int(cost.get("dust", 0)):
		return false
	var materials: Dictionary = cost.get("materials", {})
	return materials.keys().all(func(id: StringName) -> bool: return GameState.items.get(id, 0) >= materials[id])


static func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	GameState.chimes -= int(cost.get("chimes", 0))
	GameState.dust -= int(cost.get("dust", 0))
	for id: StringName in cost.get("materials", {}):
		GameState.items[id] -= cost.materials[id]
		if GameState.items[id] <= 0:
			GameState.items.erase(id)
	return true


static func buy(id: StringName) -> bool:
	if GameState.items.has(id) or not pay({"chimes": ItemDatabase.get_item(id).price}):
		return false
	GameState.add_item(id)
	return true


static func make(id: StringName) -> bool:
	if GameState.items.has(id) or not pay({"materials": MAKE[id][0], "chimes": MAKE[id][1]}):
		return false
	GameState.add_item(id)
	return true


static func improve(id: StringName) -> bool:
	var limit := MAX_FLASK if id == &"flask" else MAX_PLUS
	if GameState.plus(id) >= limit or not pay(upgrade_cost(id)):
		return false
	GameState.upgrades[id] = GameState.plus(id) + 1
	GameState.changed.emit()
	return true


static func sell(id: StringName) -> bool:
	if not pay({"materials": {id: 1}}):
		return false
	GameState.add_chimes(ItemDatabase.get_item(id).price)
	return true
