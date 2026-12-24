class_name Hurtbox
extends Area3D

signal hit_received(hit: HitInfo)
signal evaded(hit: HitInfo)

enum Team { PLAYER, ENEMY }

const LAYER := 8

@export var team := Team.ENEMY

var invulnerable := false


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false


## Returns true if the hit connected.
func receive(hit: HitInfo) -> bool:
	if invulnerable:
		evaded.emit(hit)
		return false
	hit_received.emit(hit)
	return true
