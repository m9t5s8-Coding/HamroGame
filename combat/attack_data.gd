class_name AttackData
extends Resource
## One step of a melee combo. Timing lives here, not in animations.

@export var multiplier := 1.0
@export var composure := 8.0
@export var startup := 0.1
@export var active := 0.08
@export var recovery := 0.24
## Part of recovery that must pass before the next combo step may start.
@export_range(0.0, 1.0) var chain_at := 0.35
@export var lunge := 1.0
@export var reach := 1.4
@export var radius := 1.4
@export var knockback := 3.0
@export var hit_stop := 0.04
@export var shake := 0.0
@export var heavy := false
## Swing drawn by the slash effect, in degrees.
@export var swing_from := -100.0
@export var swing_to := 100.0
@export var swing_tilt := 0.0


func total() -> float:
	return startup + active + recovery
