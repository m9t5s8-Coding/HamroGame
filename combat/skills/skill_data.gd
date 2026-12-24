class_name SkillData
extends Resource

enum Aim { GROUND, ENEMY }

@export var id: StringName
@export var display_name := ""
@export var aim := Aim.GROUND
@export var breath_cost := 20.0
@export var cooldown := 6.0
## Each Tone gets its own cooldown, so two can be laid back to back.
@export var cooldown_per_tone := false
@export var max_range := 12.0
@export var multiplier := 1.0
@export var composure := 6.0
@export var startup := 0.2
@export var recovery := 0.2
@export var effect: SkillEffect
