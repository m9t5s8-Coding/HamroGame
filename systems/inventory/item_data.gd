class_name ItemData
extends Resource

enum Kind { MATERIAL, CHARM, WEAPON, CLOAK, RELIC }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var kind := Kind.MATERIAL
## Attribute points granted while equipped, for example {&"might": 6}.
@export var bonuses: Dictionary[StringName, int] = {}
## Special effects while equipped. GameState.perk() adds them up with the talent tree's.
@export var perks: Dictionary[StringName, float] = {}
## Weapons multiply Power by this; cloaks multiply Defence.
@export var strength := 1.0
## Chimes to buy. Materials sell for this much.
@export var price := 0
@export var tint := Color("d79a4e")
