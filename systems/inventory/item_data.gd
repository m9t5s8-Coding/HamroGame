class_name ItemData
extends Resource

enum Kind { MATERIAL, CHARM }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var kind := Kind.MATERIAL
## Attribute points granted while equipped, for example {&"might": 6}.
@export var bonuses: Dictionary[StringName, int] = {}
