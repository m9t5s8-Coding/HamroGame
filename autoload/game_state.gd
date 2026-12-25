extends Node
## Everything about the player that outlives a scene: level, attributes, items, story flags.
## SaveGame writes it to disk.

signal changed
signal levelled_up(level: int)

const MAX_LEVEL := 16
const POINTS_PER_LEVEL := 2
const CHARM_SLOTS := 2
const RELIC_SLOTS := 2
const PLUS_STRENGTH := 0.07
const STARTERS: Array[StringName] = [&"cracked_bell", &"travel_cloak"]
const ATTRIBUTES: Array[StringName] = [&"vigor", &"might", &"attunement", &"breath", &"resolve"]

var level := 1
var xp := 0
var points := 0
var attributes: Dictionary[StringName, int] = {}
var items: Dictionary[StringName, int] = {}
var charms: Array[StringName] = []
var relics: Array[StringName] = []
var weapon: StringName = &"cracked_bell"
var cloak: StringName = &"travel_cloak"
## Item id, or "flask", to its + level.
var upgrades: Dictionary[StringName, int] = {}
var talents: Array[StringName] = []
var skill_points := 0
var chimes := 0
var dust := 0
var flags: Dictionary[StringName, bool] = {}
## Time of day, 0 to 24.
var hour := 8.0
## The region last visited, which Continue returns to.
var region: StringName = &"dhunvale"
## Where to appear in the next region.
var entry: StringName = &"village"
## Times Ondru was rung back on this visit. Not saved.
var rings_back := 0

var _perks: Dictionary[StringName, float] = {}


func _ready() -> void:
	changed.connect(_count_perks)
	reset()


func reset() -> void:
	level = 1
	xp = 0
	points = 0
	for attribute in ATTRIBUTES:
		attributes[attribute] = 0
	items.clear()
	for id in STARTERS:
		items[id] = 1
	charms.clear()
	relics.clear()
	weapon = STARTERS[0]
	cloak = STARTERS[1]
	upgrades.clear()
	talents.clear()
	skill_points = 0
	chimes = 0
	dust = 0
	flags.clear()
	hour = 8.0
	region = &"dhunvale"
	entry = &"village"
	rings_back = 0
	changed.emit()


# --- Growth -----------------------------------------------------------------

func add_xp(amount: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= StatCurves.xp_to_next(level):
		xp -= StatCurves.xp_to_next(level)
		level += 1
		points += POINTS_PER_LEVEL
		skill_points += 1
		levelled_up.emit(level)
	if level >= MAX_LEVEL:
		xp = 0
	changed.emit()


## Rewards are a share of one level, so the curve stays predictable.
func add_xp_share(share: float, at_level := level) -> void:
	add_xp(maxi(roundi(StatCurves.xp_to_next(at_level) * share), 1))


func spend_point(attribute: StringName) -> bool:
	if points <= 0:
		return false
	points -= 1
	attributes[attribute] += 1
	changed.emit()
	return true


func learn(id: StringName) -> bool:
	var before := TalentTree.needs(id)
	if talents.has(id) or skill_points < TalentTree.cost(id) or (before and not talents.has(before)):
		return false
	skill_points -= TalentTree.cost(id)
	talents.append(id)
	changed.emit()
	return true


func unlearn_all() -> void:
	for id in talents:
		skill_points += TalentTree.cost(id)
	talents.clear()
	changed.emit()


func respec() -> void:
	for attribute in ATTRIBUTES:
		points += attributes[attribute]
		attributes[attribute] = 0
	changed.emit()


# --- Derived stats ----------------------------------------------------------

## Soft-capped points plus charm bonuses, as a fraction. 0.01 means one percent.
func bonus(attribute: StringName) -> float:
	var total := StatCurves.soft_cap(attributes[attribute])
	for id in charms:
		total += ItemDatabase.get_item(id).bonuses.get(attribute, 0)
	return total * 0.01


func max_health() -> float:
	return StatCurves.health(level) * (1.0 + bonus(&"vigor"))


func power() -> float:
	return StatCurves.power(level) * strength_of(weapon)


func defence() -> float:
	return StatCurves.defence(level) * strength_of(cloak) * (1.0 + bonus(&"resolve"))


func strength_of(id: StringName) -> float:
	return ItemDatabase.get_item(id).strength * (1.0 + PLUS_STRENGTH * plus(id))


func plus(id: StringName) -> int:
	return upgrades.get(id, 0)


## Total of one special effect across everything worn and learnt. Zero means it is absent.
func perk(id: StringName) -> float:
	return _perks.get(id, 0.0)


func _count_perks() -> void:
	_perks.clear()
	for id: StringName in [weapon, cloak] + charms + relics:
		var given := ItemDatabase.get_item(id).perks
		for name in given:
			_perks[name] = _perks.get(name, 0.0) + given[name]
	for id in talents:
		var node: Array = TalentTree.NODES[id]
		_perks[node[4]] = _perks.get(node[4], 0.0) + node[5]


## Each Humming Stone adds a little stamina.
func stamina_bonus() -> float:
	return bonus(&"resolve") * 0.5 + 0.03 * count_flags("stone:")


# --- Items ------------------------------------------------------------------

func add_item(id: StringName) -> void:
	items[id] = items.get(id, 0) + 1
	EventBus.item_gained.emit(ItemDatabase.get_item(id))
	changed.emit()


func add_chimes(amount: int) -> void:
	chimes += amount
	EventBus.gained.emit("+ %d chimes" % amount)
	changed.emit()


func add_dust(amount: int) -> void:
	dust += amount
	EventBus.gained.emit("+ %d Bronze Dust" % amount)
	changed.emit()


func is_worn(id: StringName) -> bool:
	return id == weapon or id == cloak or charms.has(id) or relics.has(id)


## Puts an owned item on, or takes a charm or relic off. False when there is no free slot.
func wear(id: StringName) -> bool:
	if items.get(id, 0) <= 0:
		return false
	match ItemDatabase.get_item(id).kind:
		ItemData.Kind.WEAPON: weapon = id
		ItemData.Kind.CLOAK: cloak = id
		ItemData.Kind.CHARM: return toggle_charm(id)
		ItemData.Kind.RELIC:
			if relics.has(id):
				relics.erase(id)
			elif relics.size() < RELIC_SLOTS:
				relics.append(id)
			else:
				return false
		_: return false
	changed.emit()
	return true


func toggle_charm(id: StringName) -> bool:
	if charms.has(id):
		charms.erase(id)
	elif charms.size() < CHARM_SLOTS and items.get(id, 0) > 0:
		charms.append(id)
	else:
		return false
	changed.emit()
	return true


## Tide, Volt and Gale from the start. Others are taught.
func knows_tone(tone: Tone.Type) -> bool:
	return tone != Tone.Type.EMBER or has_flag(&"tone:ember")


# --- Flags ------------------------------------------------------------------

func set_flag(flag: StringName) -> void:
	flags[flag] = true
	changed.emit()


func has_flag(flag: StringName) -> bool:
	return flags.get(flag, false)


func clear_flags(prefix: String) -> void:
	for flag: StringName in flags.keys():
		if flag.begins_with(prefix):
			flags.erase(flag)


func count_flags(prefix: String) -> int:
	var total := 0
	for flag in flags:
		if flags[flag] and flag.begins_with(prefix):
			total += 1
	return total


# --- Saving -----------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"level": level, "xp": xp, "points": points, "attributes": attributes, "items": items,
			"charms": charms, "relics": relics, "weapon": weapon, "cloak": cloak, "upgrades": upgrades,
			"talents": talents, "skill_points": skill_points, "chimes": chimes, "dust": dust, "flags": flags, "hour": hour, "region": region, "entry": entry}


func from_dict(data: Dictionary) -> void:
	reset()
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	xp = int(data.get("xp", 0))
	points = int(data.get("points", 0))
	for id: String in data.get("attributes", {}):
		if ATTRIBUTES.has(StringName(id)):
			attributes[StringName(id)] = int(data.attributes[id])
	for id: String in data.get("items", {}):
		if ItemDatabase.exists(StringName(id)):
			items[StringName(id)] = int(data.items[id])
	for id: String in data.get("flags", {}):
		flags[StringName(id)] = bool(data.flags[id])
	_load_gear(data)
	hour = fposmod(float(data.get("hour", 8.0)), 24.0)
	region = StringName(str(data.get("region", "dhunvale")))
	if not Region.SCENES.has(region):
		region = &"dhunvale"
	entry = StringName(str(data.get("entry", "village")))
	changed.emit()


## Also brings saves from before equipment existed up to date.
func _load_gear(data: Dictionary) -> void:
	if has_flag(&"kite_cloak"):
		items.get_or_add(&"kite_cloak", 1)
	if has_flag(&"ondru_released"):
		items.get_or_add(&"undertow_bell", 1)
	for id: String in data.get("charms", []) + data.get("relics", []) + [data.get("weapon", ""), data.get("cloak", "")]:
		if items.has(StringName(id)) and not is_worn(StringName(id)):
			wear(StringName(id))
	for id: String in data.get("upgrades", {}):
		upgrades[StringName(id)] = clampi(int(data.upgrades[id]), 0, Recipes.MAX_PLUS)
	skill_points = int(data.get("skill_points", level - 1))
	for id: String in data.get("talents", []):
		if TalentTree.NODES.has(StringName(id)):
			talents.append(StringName(id))
	chimes = maxi(int(data.get("chimes", 0)), 0)
	dust = maxi(int(data.get("dust", 0)), 0)
