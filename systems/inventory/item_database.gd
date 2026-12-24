class_name ItemDatabase

const ITEMS: Array[ItemData] = [
	preload("res://data/items/river_clay.tres"),
	preload("res://data/items/marsh_reed.tres"),
	preload("res://data/items/soft_copper.tres"),
	preload("res://data/items/kettle_lid.tres"),
	preload("res://data/items/reed_knot.tres"),
	preload("res://data/items/copper_ring.tres"),
	preload("res://data/items/clapper_charm.tres"),
	preload("res://data/items/verdigris_plate.tres"),
	preload("res://data/items/school_chalk.tres"),
]


static func get_item(id: StringName) -> ItemData:
	for item in ITEMS:
		if item.id == id:
			return item
	push_error("Unknown item: %s" % id)
	return null
