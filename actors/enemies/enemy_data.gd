class_name EnemyData
extends Resource
## Numbers every enemy has. Attack timings belong to each enemy's own script.

@export var display_name := "Enemy"
## Health at level 1. Grows with level so that time to defeat stays steady.
@export var health := 90.0
@export var composure := 40.0
@export var opening_time := 3.0
@export var notice_range := 14.0

@export_group("Rewards")
## Share of one level's XP.
@export var xp_share := 0.02
@export var material_id: StringName
@export_range(0.0, 1.0) var material_chance := 0.4
@export var charm_id: StringName
@export_range(0.0, 1.0) var charm_chance := 0.12
