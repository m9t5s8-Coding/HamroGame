extends Node
## Everything about the player that outlives a scene: level, attributes, items, story flags.
## SaveGame writes it to disk.

signal changed
signal levelled_up(level: int)

const MAX_LEVEL := 8
const POINTS_PER_LEVEL := 2
const CHARM_SLOTS := 2
const ATTRIBUTES: Array[StringName] = [&"vigor", &"might", &"attunement", &"breath", &"resolve"]

var level := 1
var xp := 0
var points := 0
var attributes: Dictionary[StringName, int] = {}
var items: Dictionary[StringName, int] = {}
var charms: Array[StringName] = []
var flags: Dictionary[StringName, bool] = {}
## Time of day, 0 to 24.
var hour := 8.0
## Where to appear in the next region.
var entry: StringName = &"village"
## Times Ondru was rung back on this visit. Not saved.
var rings_back := 0


func _ready() -> void:
	reset()


func reset() -> void:
	level = 1
	xp = 0
	points = 0
	for attribute in ATTRIBUTES:
		attributes[attribute] = 0
	items.clear()
	charms.clear()
	flags.clear()
	hour = 8.0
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
	return StatCurves.power(level)


func defence() -> float:
	return StatCurves.defence(level) * (1.0 + bonus(&"resolve"))


## Each Humming Stone adds a little stamina.
func stamina_bonus() -> float:
	return bonus(&"resolve") * 0.5 + 0.03 * count_flags("stone:")


# --- Items ------------------------------------------------------------------

func add_item(id: StringName) -> void:
	items[id] = items.get(id, 0) + 1
	EventBus.item_gained.emit(ItemDatabase.get_item(id))
	changed.emit()


func toggle_charm(id: StringName) -> bool:
	if charms.has(id):
		charms.erase(id)
	elif charms.size() < CHARM_SLOTS and items.get(id, 0) > 0:
		charms.append(id)
	else:
		return false
	changed.emit()
	return true


func has_charm(id: StringName) -> bool:
	return charms.has(id)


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
			"charms": charms, "flags": flags, "hour": hour, "entry": entry}


func from_dict(data: Dictionary) -> void:
	reset()
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	xp = int(data.get("xp", 0))
	points = int(data.get("points", 0))
	for id: String in data.get("attributes", {}):
		if ATTRIBUTES.has(StringName(id)):
			attributes[StringName(id)] = int(data.attributes[id])
	for id: String in data.get("items", {}):
		if ItemDatabase.get_item(StringName(id)):
			items[StringName(id)] = int(data.items[id])
	for id: String in data.get("charms", []):
		if items.has(StringName(id)) and charms.size() < CHARM_SLOTS:
			charms.append(StringName(id))
	for id: String in data.get("flags", {}):
		flags[StringName(id)] = bool(data.flags[id])
	hour = fposmod(float(data.get("hour", 8.0)), 24.0)
	entry = StringName(str(data.get("entry", "village")))
	changed.emit()
