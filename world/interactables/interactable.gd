class_name Interactable
extends Node3D
## Attach to anything the player can use with the interact button.

signal interacted(player: Player)

@export var prompt := "Use"
@export var enabled := true
## How far above or below the player it can be.
@export var reach_up := 2.5


## The closest usable thing, preferring what the player faces.
static func best_for(player: Player, reach: float) -> Interactable:
	var best: Interactable = null
	var best_score := INF
	var forward := Vector3(-sin(player.facing), 0.0, -cos(player.facing))
	for thing: Interactable in player.get_tree().get_nodes_in_group(&"interactables"):
		var offset := thing.global_position - player.global_position
		var rise := absf(offset.y)
		offset.y = 0.0
		if not thing.enabled or rise > thing.reach_up or offset.length() > reach:
			continue
		var score := offset.length() + forward.angle_to(offset) * 0.5
		if score < best_score:
			best_score = score
			best = thing
	return best


func _ready() -> void:
	add_to_group(&"interactables")


func interact(player: Player) -> void:
	interacted.emit(player)
