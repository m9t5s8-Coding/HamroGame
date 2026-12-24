extends Node
## Facts that several unrelated systems care about. Keep this list short.

@warning_ignore_start("unused_signal")
signal hit_landed(position: Vector3, amount: float, critical: bool, in_opening: bool)
signal enemy_defeated(enemy: Node3D)
signal enemy_opened(enemy: Node3D)
signal player_died
signal clear_moment
signal chord_formed(chord: ChordData)
signal notice(text: String)
signal item_gained(item: ItemData)
## Anything else worth a line in the corner, such as chimes.
signal gained(text: String)
## A path to a JSON conversation, or a ready-made Dictionary in the same shape.
signal dialogue_requested(source: Variant)
signal dialogue_action(action: String)
## Something a quest might care about, such as "camp:canal_low" or "kite_taken".
signal happened(event: String)
@warning_ignore_restore("unused_signal")
