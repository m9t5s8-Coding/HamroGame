class_name Player
extends CharacterBody3D
## Movement, combat and the Weaver's skills. Tuning lives in data/player_tuning.tres;
## level, attributes and items live in GameState.

signal state_changed(state: State)

enum State { MOVE, DASH, ATTACK, GUARD, SKILL, DRINK, HURT, DEAD, TALK, CLIMB }

const GLIDE_FALL := 2.4
const HURT_TIME := 0.28
const HURT_GRACE := 0.5
const LOOM_KEY := &"loom_step"
const INTERACT_RANGE := 2.6
const WALK_SPEED := 2.6
## A ledge this far above the feet can be grabbed, so a jump reaches one about 3.4 m up.
const GRAB_HEIGHT := 1.75
const CLIMB_TIME := 0.42

@export var tuning: PlayerTuning
@export var camera_rig: CameraRig

var state := State.MOVE
var state_time := 0.0
## Yaw in radians. The body never rotates; only the model does.
var facing := 0.0
var breath := 0.0
var stamina := 0.0
var flasks := 0
var tone := Tone.Type.TIDE
var combo_step := 0
var god_mode := false
## Set by places: the Kite-cloak only finds wind on Kite Hill for now.
var can_glide := false
## Deep water makes jumps lower.
var jump_scale := 1.0
var is_sprinting := false
var is_walking := false
## The next skill costs no Breath. Granted by a Clear Moment.
var free_skill := false
var active_skill: SkillData
var nearby: Interactable
## Counted for the Unfinished Bar.
var skills_used := 0

var _buffered := {
	&"jump": 0.0, &"attack": 0.0, &"heavy": 0.0, &"dash": 0.0, &"loom_step": 0.0,
	&"skill_1": 0.0, &"skill_2": 0.0, &"skill_3": 0.0, &"flask": 0.0,
}
var _cooldowns: Dictionary[StringName, float] = {}
var _coyote := 0.0
var _stamina_wait := 0.0
var _combo_wait := 0.0
var _grace := 0.0
var _clear_wait := 0.0
var _parry_wait := 0.0
var _can_parry := false
var _air_dash_ready := true
var _dash_velocity := Vector3.ZERO
var _dash_time := 0.28
var _dash_safe := 0.18
var _attack_data: AttackData
var _attack_hits := {}
var _attack_started := false
var _aim: SkillAim
var _released := false
var _was_on_floor := true
var _spawn := Transform3D.IDENTITY
var _guard_latched := false
var _twin_field := false
var _trail_wait := 0.0
var _noise_wait := 0.0
var _still_time := 0.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO

@onready var health: HealthComponent = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var model: PlayerModel = $Model


func _ready() -> void:
	add_to_group(&"player")
	model.player = self
	_spawn = global_transform
	_attack_data = tuning.combo[0]
	hurtbox.hit_received.connect(_on_hit)
	hurtbox.evaded.connect(_on_evaded)
	health.died.connect(_on_died)
	GameState.changed.connect(func() -> void: health.rescale(GameState.max_health()))
	GameState.levelled_up.connect(_on_levelled_up)
	revive()


func revive() -> void:
	global_transform = _spawn
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	refill()
	_set_state(State.MOVE)


## Moves the player and makes this the place they come back to.
func place_at(point: Vector3, yaw := 0.0) -> void:
	_spawn = Transform3D(Basis.IDENTITY, point)
	global_transform = _spawn
	facing = yaw
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func refill() -> void:
	health.reset(GameState.max_health())
	breath = max_breath()
	stamina = max_stamina()
	flasks = max_flasks()
	free_skill = false
	_cooldowns.clear()


# --- Values other systems read ----------------------------------------------

func max_flasks() -> int:
	return tuning.flasks + GameState.plus(&"flask")


func refill_flasks() -> void:
	flasks = max_flasks()


func loom_cooldown() -> float:
	return tuning.loom_cooldown - GameState.perk(&"loom_quick")


## With the Unfinished Bar, every fourth skill costs nothing.
func is_next_free() -> bool:
	return free_skill or (GameState.perk(&"fourth_free") > 0.0 and skills_used % 4 == 3)


func max_breath() -> float:
	return tuning.max_breath * (1.0 + GameState.bonus(&"breath"))


func max_stamina() -> float:
	return tuning.max_stamina * (1.0 + GameState.stamina_bonus())


func current_attack() -> AttackData:
	return _attack_data


func cooldown_left(skill: SkillData) -> float:
	return _cooldowns.get(_cooldown_key(skill), 0.0)


func loom_cooldown_left() -> float:
	return _cooldowns.get(LOOM_KEY, 0.0)


func can_afford(cost: float) -> bool:
	return is_next_free() or breath >= cost


func make_hit(multiplier: float, composure: float, is_skill := false) -> HitInfo:
	var hit := HitInfo.new()
	hit.source = self
	hit.power = GameState.power() * (1.0 + GameState.bonus(&"attunement" if is_skill else &"might"))
	if health.ratio() < 0.4:
		hit.power *= 1.0 + GameState.perk(&"last_ember")
	hit.multiplier = multiplier
	hit.composure = composure * (1.0 + (0.0 if is_skill else GameState.bonus(&"might") * 0.5 + GameState.perk(&"hit_composure")))
	hit.critical = randf() < tuning.crit_chance
	return hit


# --- Called by other systems ------------------------------------------------

func on_chord_formed() -> void:
	breath = minf(breath + tuning.chord_refund, max_breath())


func swap_tone() -> void:
	tone = ((tone + 1) % Tone.Type.size()) as Tone.Type
	if not GameState.knows_tone(tone):
		tone = ((tone + 1) % Tone.Type.size()) as Tone.Type
	Sfx.play(&"tell", global_position, -14.0, 0.8 + 0.2 * tone)


## Pulled along by a Pull Thread on something too heavy to move.
func yank(direction: Vector3, distance: float) -> void:
	if distance > 0.2:
		_begin_dash(direction, distance, 0.25, 0.25)


func set_talking(talking: bool) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if talking:
		_set_state(State.TALK)
	elif state == State.TALK:
		_set_state(State.MOVE)
		for action: StringName in _buffered:
			_consume(action)


# --- Frame ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	state_time += delta
	_tick_timers(delta)
	if state != State.TALK and state != State.DEAD:
		_read_input()

	match state:
		State.MOVE: _move(delta)
		State.DASH: _dash()
		State.ATTACK: _attack(delta)
		State.GUARD: _guard(delta)
		State.SKILL: _skill(delta)
		State.DRINK: _drink(delta)
		State.HURT: _hurt(delta)
		State.DEAD, State.TALK: _brake(delta)
		State.CLIMB: _climb()

	if state != State.DASH and state != State.CLIMB:
		_apply_gravity(delta)
	hurtbox.invulnerable = god_mode or _grace > 0.0 or state in [State.DEAD, State.TALK] \
			or (state == State.DASH and state_time <= _dash_safe)
	if state != State.CLIMB:
		move_and_slide()
	_after_move()
	_make_footsteps(delta)


# --- States -----------------------------------------------------------------

func _move(delta: float) -> void:
	var wish := _wish_direction()
	is_sprinting = is_sprinting and Input.is_action_pressed(&"dash") and wish.length() > 0.5
	_steer(wish, tuning.sprint_speed if is_sprinting else (WALK_SPEED if is_walking else tuning.run_speed), delta)
	if is_sprinting and is_on_floor() and GameState.perk(&"tide_trail") > 0.0:
		_leave_trail(delta)
	if wish != Vector3.ZERO:
		_face(wish)

	if _try_escape() or _try_climb(wish):
		return
	if _wants(&"jump") and _coyote > 0.0:
		_consume(&"jump")
		_coyote = 0.0
		var lift := 1.0
		if ToneField.find_at(global_position, Tone.Type.GALE):
			lift = tuning.gale_jump_scale
			Sfx.play(&"wind", global_position)
		velocity.y = sqrt(2.0 * tuning.gravity * tuning.jump_height * jump_scale * lift * (1.0 + GameState.perk(&"jump")))
		Sfx.play(&"jump", global_position, -8.0)
	elif is_on_floor():
		if _try_skills():
			return
		if _wants(&"flask"):
			_try_drink()
		elif _wants(&"heavy") and stamina >= tuning.heavy_stamina:
			_spend_stamina(tuning.heavy_stamina)
			_start_attack(tuning.heavy_attack, &"heavy")
		elif _wants(&"attack"):
			_start_combo(combo_step if _combo_wait > 0.0 else 0)
		elif _guard_held() and stamina > 0.0:
			_can_parry = _parry_wait <= 0.0
			_set_state(State.GUARD)


## Jump at a ledge and hold towards it to pull yourself up.
func _try_climb(wish: Vector3) -> bool:
	if is_on_floor() or wish.length() < 0.3 or velocity.y > 5.5 or not GameState.has_flag(&"root_grip"):
		return false
	var ahead := wish.normalized()
	var space := get_world_3d().direct_space_state
	var wall := {}
	for height: float in [0.9, 0.3, 1.4]:
		var from := global_position + Vector3.UP * height
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * 0.8, 1))
		if wall:
			break
	if wall.is_empty() or wall.normal.y > 0.5:
		return false
	var over: Vector3 = wall.position + ahead * 0.4
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(over.x, global_position.y + GRAB_HEIGHT, over.z), Vector3(over.x, global_position.y + 0.5, over.z), 1))
	if top.is_empty() or top.normal.y < 0.75:
		return false
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.4
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = body
	room.transform.origin = top.position + Vector3.UP * 0.85
	room.collision_mask = 1
	if not space.intersect_shape(room, 1).is_empty():
		return false
	_climb_from = global_position
	_climb_to = top.position + Vector3.UP * 0.02
	velocity = Vector3.ZERO
	_face(ahead)
	Sfx.play(&"step_wood", global_position, -6.0, 0.8)
	_set_state(State.CLIMB)
	return true


## Up first, then over the edge.
func _climb() -> void:
	velocity = Vector3.ZERO
	var t := clampf(state_time / CLIMB_TIME, 0.0, 1.0)
	var up := smoothstep(0.0, 0.65, t)
	var over := smoothstep(0.5, 1.0, t)
	global_position = Vector3(lerpf(_climb_from.x, _climb_to.x, over), lerpf(_climb_from.y, _climb_to.y, up), lerpf(_climb_from.z, _climb_to.z, over))
	if t >= 1.0:
		_air_dash_ready = true
		_set_state(State.MOVE)


## Moving makes noise by pace. Standing still a moment helps those who wear the right relic.
func _make_footsteps(delta: float) -> void:
	var pace := Vector2(velocity.x, velocity.z).length()
	_still_time = _still_time + delta if pace < 0.2 and state == State.MOVE else 0.0
	if _still_time > 1.0:
		breath = minf(breath + GameState.perk(&"still_breath") * delta, max_breath())
	_noise_wait -= delta
	if _noise_wait > 0.0 or not is_on_floor() or pace < 0.5 or state in [State.DEAD, State.TALK]:
		return
	_noise_wait = 0.3
	Hearing.noise(self, global_position, Hearing.WALK if pace < 3.4 else (Hearing.SPRINT if pace > 7.0 else Hearing.RUN))


func _dash() -> void:
	velocity = _dash_velocity
	if state_time < _dash_time:
		return
	if _twin_field:
		_twin_field = false
		_lay_field(global_position, tuning.loom_field_radius, 5.0)
	is_sprinting = Input.is_action_pressed(&"dash")
	velocity = _dash_velocity.normalized() * (tuning.sprint_speed if is_sprinting else tuning.run_speed)
	_set_state(State.MOVE)


func _attack(delta: float) -> void:
	state_time += delta * GameState.perk(&"attack_speed")
	var attack := _attack_data
	var is_heavy := attack == tuning.heavy_attack
	var strike_end := attack.startup + attack.active
	if state_time < strike_end:
		var push := _forward() * attack.lunge / strike_end
		velocity.x = push.x
		velocity.z = push.z
	else:
		_brake(delta)

	if state_time < attack.startup:
		# Attacks may still turn towards the target during wind-up.
		_aim_assist()
		if is_heavy and not Input.is_action_pressed(&"heavy"):
			_set_state(State.MOVE)
			return
	elif not _attack_started:
		_attack_started = true
		SlashEffect.spawn(model, attack)
		Hearing.noise(self, global_position, Hearing.SWING)
		Sfx.play(&"swing", global_position, -4.0, 0.8 if attack.heavy else 1.1)
	if state_time >= attack.startup and state_time < strike_end:
		_strike(attack)
	elif _try_escape():
		return

	var recovered := (state_time - strike_end) / attack.recovery
	if recovered < attack.chain_at:
		return
	if _wants(&"attack"):
		_start_combo(0 if is_heavy else (combo_step + 1) % tuning.combo.size())
	elif _wants(&"heavy") and not is_heavy and stamina >= tuning.heavy_stamina:
		_spend_stamina(tuning.heavy_stamina)
		_start_attack(tuning.heavy_attack, &"heavy")
	elif _try_skills():
		return
	elif recovered >= 1.0:
		combo_step = 0 if is_heavy else (combo_step + 1) % tuning.combo.size()
		_combo_wait = tuning.combo_reset
		_set_state(State.MOVE)


func _guard(delta: float) -> void:
	_steer(_wish_direction(), tuning.guard_speed, delta)
	_aim_assist()
	_stamina_wait = maxf(_stamina_wait, 0.2)
	if _try_escape():
		return
	if not _guard_held() or not is_on_floor():
		_parry_wait = tuning.parry_reset
		_set_state(State.MOVE)


func _skill(delta: float) -> void:
	_brake(delta)
	if not _released and _try_escape():
		return
	if not _released and state_time >= active_skill.startup:
		_released = true
		_pay(active_skill.breath_cost)
		_cooldowns[_cooldown_key(active_skill)] = active_skill.cooldown
		if _aim.target and not is_instance_valid(_aim.target):
			_aim.target = null
		Hearing.noise(self, _aim.point, Hearing.SPELL)
		active_skill.effect.apply(self, active_skill, _aim)
		if state != State.SKILL:
			return
	if state_time >= active_skill.startup + active_skill.recovery:
		_set_state(State.MOVE)


func _drink(delta: float) -> void:
	_brake(delta)
	if _try_escape():
		return
	if not _released and state_time >= tuning.flask_heal_at:
		_released = true
		flasks -= 1
		health.heal(health.maximum * tuning.flask_heal * (1.0 - GameState.perk(&"flask_weak")))
		Burst.spawn(get_parent(), global_position + Vector3.UP, Color("ffd98a"), 14, 3.0, 0.07)
	if state_time >= tuning.flask_time:
		_set_state(State.MOVE)


func _hurt(delta: float) -> void:
	_brake(delta * 0.35)
	if state_time >= HURT_TIME:
		_set_state(State.MOVE)


# --- Actions ----------------------------------------------------------------

func _try_escape() -> bool:
	return _try_dash() or _try_loom_step()


func _try_dash() -> bool:
	if not _wants(&"dash") or stamina < _dash_cost():
		return false
	if not is_on_floor():
		if not _air_dash_ready:
			return false
		_air_dash_ready = false
	_consume(&"dash")
	_spend_stamina(_dash_cost())
	Sfx.play(&"dash", global_position, -2.0)
	_begin_dash(_escape_direction(), tuning.dash_distance, tuning.dash_time, tuning.dash_safe_time)
	return true


## Weaver's mobility skill: blink away and leave the current Tone behind.
func _try_loom_step() -> bool:
	if not _wants(&"loom_step"):
		return false
	if loom_cooldown_left() > 0.0 or not can_afford(tuning.loom_cost):
		_refuse(&"loom_step")
		return false
	_consume(&"loom_step")
	_pay(tuning.loom_cost)
	_cooldowns[LOOM_KEY] = loom_cooldown()
	if is_on_floor():
		_lay_field(global_position, tuning.loom_field_radius, 5.0)
	Sfx.play(Tone.SOUNDS[tone], global_position, -4.0, 1.4)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 0.8, Tone.COLOURS[tone], 16, 4.0, 0.08)
	_begin_dash(_escape_direction(), tuning.loom_distance, tuning.loom_time, tuning.loom_time)
	_twin_field = GameState.perk(&"loom_twin") > 0.0
	return true


func _begin_dash(direction: Vector3, distance: float, seconds: float, safe: float) -> void:
	_twin_field = false
	_guard_latched = false
	_dash_velocity = direction * distance / seconds
	_dash_time = seconds
	_dash_safe = safe
	_face(direction)
	_combo_wait = 0.0
	_set_state(State.DASH)


## Lays the current Tone at a point, which may complete a Chord.
func _lay_field(at: Vector3, radius: float, seconds: float) -> void:
	var field := ToneField.spawn(get_parent(), at, tone, radius, seconds)
	if ChordResolver.resolve_field(field, self):
		on_chord_formed()


func _leave_trail(delta: float) -> void:
	_trail_wait -= delta
	if _trail_wait <= 0.0:
		_trail_wait = 0.35
		ToneField.spawn(get_parent(), global_position, Tone.Type.TIDE, 1.5, 2.5, true)


func _dash_cost() -> float:
	return tuning.dash_cost * (1.0 - GameState.perk(&"dash_saving"))


## Held, or switched on and off when the player prefers that.
func _guard_held() -> bool:
	return _guard_latched if Settings.on("guard_toggle") else Input.is_action_pressed(&"guard")


func _start_combo(step: int) -> void:
	combo_step = step
	_start_attack(tuning.combo[step], &"attack")


func _start_attack(attack: AttackData, action: StringName) -> void:
	_consume(action)
	_attack_data = attack
	_attack_hits.clear()
	_attack_started = false
	var wish := _wish_direction()
	if wish != Vector3.ZERO:
		_face(wish)
	_aim_assist()
	_set_state(State.ATTACK)


func _strike(attack: AttackData) -> void:
	var hit := make_hit(attack.multiplier, attack.composure)
	if attack == tuning.heavy_attack:
		hit.multiplier *= 1.0 + GameState.perk(&"heavy_power")
	hit.heavy = attack.heavy
	hit.knockback = _forward() * attack.knockback
	var centre := global_position + Vector3.UP * 0.8 + _forward() * attack.reach
	var struck := HitQuery.strike(self, centre, attack.radius, Hurtbox.Team.ENEMY, hit, _attack_hits)
	if struck.is_empty():
		return
	Hearing.noise(self, global_position, Hearing.BLOW)
	if attack == tuning.combo.back() and GameState.perk(&"finisher_field") > 0.0:
		_lay_field(global_position + _forward() * attack.reach, 2.0, 4.0)
	breath = minf(breath + (tuning.breath_per_hit + GameState.perk(&"breath_hit")) * struck.size(), max_breath())
	GameFeel.hit_stop(attack.hit_stop)
	if attack.shake > 0.0:
		GameFeel.shake(attack.shake)
	Sfx.play(&"hit_big" if attack.heavy else &"hit", struck[0].global_position)
	for box in struck:
		var near_side := box.global_position.lerp(centre, 0.5)
		Burst.spawn(get_parent(), near_side, Color("fff3c4"), 15 if attack.heavy else 8, 5.0, 0.08)


func _try_skills() -> bool:
	for i in tuning.skills.size():
		var action := StringName("skill_%d" % (i + 1))
		if not _wants(action):
			continue
		var skill := tuning.skills[i]
		if cooldown_left(skill) > 0.0 or not can_afford(skill.breath_cost):
			_refuse(action)
			continue
		_consume(action)
		active_skill = skill
		_aim = _pick_aim(skill)
		var towards := _aim.point - global_position
		towards.y = 0.0
		if towards.length() > 0.3:
			_face(towards)
		_released = false
		_set_state(State.SKILL)
		return true
	return false


func _try_drink() -> void:
	_consume(&"flask")
	if flasks <= 0 or health.ratio() >= 1.0:
		return
	_released = false
	Sfx.play(&"drink", global_position)
	_set_state(State.DRINK)


func _refuse(action: StringName) -> void:
	_consume(action)
	Sfx.play(&"tell", global_position, -16.0, 0.5)


## Locked target first, otherwise whatever the camera is looking at.
func _pick_aim(skill: SkillData) -> SkillAim:
	var aim := SkillAim.new()
	var locked := camera_rig.lock_target if camera_rig else null
	if skill.aim == SkillData.Aim.ENEMY:
		aim.target = locked if locked and _in_reach(locked, skill.max_range) else _enemy_in_view(skill.max_range)
		if aim.target:
			aim.point = aim.target.global_position
			return aim
	var goal := global_position + _forward() * 5.0
	if locked:
		goal = locked.global_position
	elif camera_rig:
		goal = camera_rig.aim_point(skill.max_range)
	aim.point = _settle(goal, skill.max_range)
	return aim


func _in_reach(enemy: Enemy, reach: float) -> bool:
	if enemy.global_position.distance_to(global_position) > reach:
		return false
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, enemy.hurtbox.global_position, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _enemy_in_view(reach: float) -> Enemy:
	var forward := Vector3(-sin(camera_rig.yaw), 0.0, -cos(camera_rig.yaw)) if camera_rig else _forward()
	var best: Enemy = null
	var best_score := INF
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var angle := forward.angle_to(offset)
		var score := offset.length() + angle * 14.0
		if angle < 0.6 and score < best_score and _in_reach(enemy, reach):
			best_score = score
			best = enemy
	return best


## Limits a ground point to range, stops it at walls and drops it to the floor.
func _settle(goal: Vector3, reach: float) -> Vector3:
	var offset := goal - global_position
	offset.y = 0.0
	goal = global_position + offset.limit_length(reach)
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, goal + Vector3.UP, 1))
	if wall:
		goal = wall.position + wall.normal * 0.3
	var from := Vector3(goal.x, global_position.y + 1.5, goal.z)
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0, 1))
	return ground.position if ground else goal


# --- Reactions --------------------------------------------------------------

func _on_hit(hit: HitInfo) -> void:
	var guarding := state == State.GUARD and not hit.unblockable and _faces(hit.source)
	var window := tuning.parry_window * (2.0 if int(Settings.values.difficulty) == 0 else 1.0)
	if guarding and (Settings.on("auto_parry") or (_can_parry and state_time <= window)):
		_parry(hit)
		return
	var amount := DamageCalc.roll(hit, GameState.defence(), false) * Settings.damage_taken()
	if guarding:
		_spend_stamina((tuning.guard_stamina_heavy if hit.heavy else tuning.guard_stamina) * (1.0 - GameState.perk(&"guard_saving")))
		Sfx.play(&"clang", global_position, 0.0, 0.8)
		health.damage(amount * (1.0 - tuning.guard_reduction))
		velocity = hit.knockback * 0.4
		if health.is_dead or stamina > 0.0:
			return
		EventBus.notice.emit("Guard broken")
	else:
		health.damage(amount)
	model.flash()
	Sfx.play(&"hurt", global_position)
	GameFeel.shake(0.6 if hit.heavy else 0.3)
	GameFeel.hit_stop(0.09 if hit.heavy else 0.05)
	if health.is_dead:
		return
	velocity = hit.knockback
	_grace = HURT_TIME + HURT_GRACE
	_set_state(State.HURT)


func _parry(hit: HitInfo) -> void:
	Sfx.play(&"parry", global_position, 3.0)
	GameFeel.hit_stop(0.14)
	GameFeel.shake(0.25)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 1.1 + _forward() * 0.7, Color("ffd98a"), 18, 7.0, 0.08)
	if hit.projectile:
		hit.projectile.reflect(self)
	elif hit.source is Enemy:
		(hit.source as Enemy).composure.damage(tuning.parry_composure)
	if GameState.perk(&"parry_ring") > 0.0:
		var wave := make_hit(0.6, 12.0)
		HitQuery.strike(self, global_position + Vector3.UP * 0.8, 3.2, Hurtbox.Team.ENEMY, wave, {})
		Burst.spawn(get_parent(), global_position + Vector3.UP * 0.4, Color("d79a4e"), 26, 9.0, 0.09)
	_grant_clear_moment()


func _on_evaded(_hit: HitInfo) -> void:
	if state == State.DASH:
		_grant_clear_moment()


func _grant_clear_moment() -> void:
	if _clear_wait > 0.0:
		return
	_clear_wait = tuning.clear_cooldown
	free_skill = true
	if GameState.perk(&"slipknot") > 0.0:
		_cooldowns.clear()
	GameFeel.clear_moment(tuning.clear_time)
	Sfx.play(&"bell", global_position, -4.0, 1.5)
	EventBus.clear_moment.emit()


func _on_levelled_up(_level: int) -> void:
	health.rescale(GameState.max_health())
	health.heal(health.maximum)
	Sfx.play(&"bell", global_position, 0.0, 1.25)
	Burst.spawn(get_parent(), global_position + Vector3.UP, Color("ffd98a"), 30, 6.0, 0.09)


func _on_died() -> void:
	velocity = Vector3.ZERO
	_set_state(State.DEAD)
	Sfx.play(&"bell", global_position, 0.0, 0.6)
	EventBus.player_died.emit()


# --- Helpers ----------------------------------------------------------------

func _set_state(next: State) -> void:
	state = next
	state_time = 0.0
	if next != State.MOVE:
		is_sprinting = false
	if next not in [State.MOVE, State.GUARD]:
		_guard_latched = false
	state_changed.emit(next)


func _tick_timers(delta: float) -> void:
	for action: StringName in _buffered:
		_buffered[action] = maxf(_buffered[action] - delta, 0.0)
	for key in _cooldowns:
		_cooldowns[key] = maxf(_cooldowns[key] - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	_clear_wait = maxf(_clear_wait - delta, 0.0)
	_parry_wait = maxf(_parry_wait - delta, 0.0)
	_stamina_wait = maxf(_stamina_wait - delta, 0.0)
	if state == State.MOVE:
		_combo_wait = maxf(_combo_wait - delta, 0.0)
	if state == State.DEAD:
		return
	breath = minf(breath + tuning.breath_regen * (1.0 + GameState.bonus(&"breath")) * delta, max_breath())
	if _stamina_wait <= 0.0:
		stamina = minf(stamina + tuning.stamina_regen * delta, max_stamina())


func _read_input() -> void:
	for action: StringName in _buffered:
		if Input.is_action_just_pressed(action):
			_buffered[action] = tuning.jump_buffer if action == &"jump" else tuning.attack_buffer
	if Input.is_action_just_pressed(&"guard"):
		_guard_latched = not _guard_latched
	if Input.is_action_just_pressed(&"walk"):
		is_walking = not is_walking
	if Input.is_action_just_pressed(&"dash"):
		is_walking = false
	if Input.is_action_just_pressed(&"swap_tone"):
		swap_tone()
	nearby = Interactable.best_for(self, INTERACT_RANGE) if state == State.MOVE else null
	if nearby and Input.is_action_just_pressed(&"interact"):
		nearby.interact(self)


func _wants(action: StringName) -> bool:
	return _buffered[action] > 0.0


func _consume(action: StringName) -> void:
	_buffered[action] = 0.0


func _cooldown_key(skill: SkillData) -> StringName:
	return StringName("%s_%d" % [skill.id, tone]) if skill.cooldown_per_tone else skill.id


func _pay(cost: float) -> void:
	var free := is_next_free()
	skills_used += 1
	if free:
		free_skill = false
	else:
		breath = maxf(breath - cost, 0.0)


func _spend_stamina(cost: float) -> void:
	stamina = maxf(stamina - cost, 0.0)
	_stamina_wait = tuning.stamina_delay


func _wish_direction() -> Vector3:
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var yaw := camera_rig.yaw if camera_rig else 0.0
	return Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, yaw)


func _escape_direction() -> Vector3:
	var wish := _wish_direction()
	return wish.normalized() if wish != Vector3.ZERO else _forward()


func _face(direction: Vector3) -> void:
	facing = atan2(-direction.x, -direction.z)


func _faces(source: Node3D) -> bool:
	if source == null:
		return false
	var towards := source.global_position - global_position
	towards.y = 0.0
	return towards.length() < 0.2 or _forward().angle_to(towards) < deg_to_rad(tuning.guard_half_angle)


func _forward() -> Vector3:
	return Vector3(-sin(facing), 0.0, -cos(facing))


func _steer(wish: Vector3, speed: float, delta: float) -> void:
	var rate := tuning.air_accel
	if is_on_floor():
		rate = tuning.ground_accel if wish != Vector3.ZERO else tuning.ground_friction
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish * speed, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _brake(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, tuning.ground_friction * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		return
	var pull := tuning.gravity * (tuning.fall_gravity_scale if velocity.y < 0.0 else 1.0)
	velocity.y = maxf(velocity.y - pull * delta, -30.0)
	if is_gliding():
		velocity.y = maxf(velocity.y, -GLIDE_FALL)


func is_gliding() -> bool:
	return can_glide and state == State.MOVE and velocity.y < 0.0 and not is_on_floor() and Input.is_action_pressed(&"jump")


func _after_move() -> void:
	if is_on_floor():
		if not _was_on_floor:
			Sfx.play(&"hit", global_position, -18.0, 0.7)
		_coyote = tuning.coyote_time
		_air_dash_ready = true
	else:
		_coyote = maxf(_coyote - get_physics_process_delta_time(), 0.0)
	_was_on_floor = is_on_floor()
	if global_position.y < -12.0:
		global_transform = _spawn
		velocity = Vector3.ZERO
		reset_physics_interpolation()


## Turns towards a calling bell, the locked target, or the closest enemy roughly ahead.
func _aim_assist() -> void:
	for bell: WallBell in get_tree().get_nodes_in_group(&"bells"):
		var to_bell := bell.global_position - global_position
		to_bell.y = 0.0
		if state != State.GUARD and bell.is_calling and to_bell.length() < 3.2:
			_face(to_bell)
			return
	var best: Enemy = camera_rig.lock_target if camera_rig else null
	if best == null:
		var closest := tuning.aim_assist_range
		for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
			var offset := enemy.global_position - global_position
			offset.y = 0.0
			if offset.length() < closest and _forward().angle_to(offset) < deg_to_rad(75.0):
				closest = offset.length()
				best = enemy
	if best:
		var towards := best.global_position - global_position
		towards.y = 0.0
		var reach := 30.0 if state == State.GUARD else tuning.aim_assist_range * 1.5
		if towards.length() > 0.1 and towards.length() < reach:
			_face(towards)
