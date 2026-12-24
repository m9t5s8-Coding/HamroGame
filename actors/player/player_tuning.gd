class_name PlayerTuning
extends Resource

@export_group("Movement")
@export var run_speed := 6.0
@export var sprint_speed := 8.5
@export var ground_accel := 60.0
@export var ground_friction := 70.0
@export var air_accel := 24.0
@export var jump_height := 1.7
@export var gravity := 24.0
@export var fall_gravity_scale := 1.45
@export var coyote_time := 0.12
@export var jump_buffer := 0.15

@export_group("Dash")
@export var dash_distance := 4.5
@export var dash_time := 0.28
@export var dash_safe_time := 0.18
@export var dash_cost := 25.0

@export_group("Resources")
@export var max_breath := 100.0
@export var breath_regen := 3.0
@export var breath_per_hit := 4.0
@export var max_stamina := 100.0
@export var stamina_regen := 35.0
@export var stamina_delay := 0.6

@export_group("Combat")
@export var attack_buffer := 0.2
@export var combo_reset := 0.6
@export var aim_assist_range := 4.5
@export var crit_chance := 0.1
@export var combo: Array[AttackData] = []

@export var heavy_attack: AttackData
@export var heavy_stamina := 15.0

@export_group("Guard")
@export var guard_speed := 2.0
@export var guard_reduction := 0.7
@export var parry_window := 0.18
## Guard must be down this long before another parry is possible, so mashing fails.
@export var parry_reset := 0.35
@export var guard_stamina := 20.0
@export var guard_stamina_heavy := 38.0
@export var parry_composure := 30.0
@export_range(0.0, 180.0) var guard_half_angle := 75.0

@export_group("Clear Moment")
@export var clear_time := 0.8
@export var clear_cooldown := 4.0

@export_group("Skills")
@export var skills: Array[SkillData] = []
## Weaver's innate passive, Second Voice.
@export var chord_refund := 10.0
@export var loom_cost := 15.0
@export var loom_cooldown := 5.0
@export var loom_distance := 6.0
@export var loom_time := 0.2
@export var loom_field_radius := 2.4
@export var gale_jump_scale := 1.9

@export_group("Flask")
@export var flasks := 3
@export var flask_heal := 0.4
@export var flask_time := 0.85
@export var flask_heal_at := 0.5
