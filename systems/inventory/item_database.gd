class_name ItemDatabase
## Every item, by id. The list is explicit so exported builds always include them.

const ITEMS: Array[ItemData] = [
	preload("res://data/items/river_clay.tres"),
	preload("res://data/items/marsh_reed.tres"),
	preload("res://data/items/soft_copper.tres"),
	preload("res://data/items/verdigris_plate.tres"),
	preload("res://data/items/kettle_lid.tres"),
	preload("res://data/items/reed_knot.tres"),
	preload("res://data/items/copper_ring.tres"),
	preload("res://data/items/school_chalk.tres"),
	preload("res://data/items/mill_token.tres"),
	preload("res://data/items/blue_bead.tres"),
	preload("res://data/items/cracked_bell.tres"),
	preload("res://data/items/reed_staff.tres"),
	preload("res://data/items/mill_hammer.tres"),
	preload("res://data/items/twin_chime.tres"),
	preload("res://data/items/verdigris_halberd.tres"),
	preload("res://data/items/undertow_bell.tres"),
	preload("res://data/items/travel_cloak.tres"),
	preload("res://data/items/reed_cloak.tres"),
	preload("res://data/items/warden_mantle.tres"),
	preload("res://data/items/kite_cloak.tres"),
	preload("res://data/items/clapper_charm.tres"),
	preload("res://data/items/wet_boots.tres"),
	preload("res://data/items/unfinished_bar.tres"),
	preload("res://data/items/borrowed_ember.tres"),
	preload("res://data/items/resin.tres"),
	preload("res://data/items/dye_moss.tres"),
	preload("res://data/items/spindle_silk.tres"),
	preload("res://data/items/amberwood.tres"),
	preload("res://data/items/wolf_ear.tres"),
	preload("res://data/items/dye_ribbon.tres"),
	preload("res://data/items/moolu_bell.tres"),
	preload("res://data/items/amber_mallet.tres"),
	preload("res://data/items/whisper_reed.tres"),
	preload("res://data/items/last_baton.tres"),
	preload("res://data/items/moth_sleeves.tres"),
	preload("res://data/items/bark_coat.tres"),
	preload("res://data/items/ember_shawl.tres"),
	preload("res://data/items/tuning_fork.tres"),
	preload("res://data/items/held_breath.tres"),
]

static var _by_id: Dictionary[StringName, ItemData] = {}


static func get_item(id: StringName) -> ItemData:
	if _by_id.is_empty():
		for item in ITEMS:
			_by_id[item.id] = item
	if not _by_id.has(id):
		push_error("Unknown item: %s" % id)
		return null
	return _by_id[id]


static func exists(id: StringName) -> bool:
	return ITEMS.any(func(item: ItemData) -> bool: return item.id == id)
