class_name VerdigrisWarden
extends Enemy
## Armoured sentry. Dry armour turns most damage; soak it and the metal gives way.
## A wide halberd sweep up close, a leaping slam from further off, and one call for help.

enum State { WATCH, WALK, SWEEP_WARN, SLAM_WARN, LEAP, RECOVER, CALL, OPEN, DEAD }

const PLATE := Color("5fa08a")
const WET_PLATE := Color("3f7f94")
const LEAP_TIME := 0.5

@export var walk_speed := 2.8
@export var turn_speed := 3.2
@export var armour_share := 0.3

@export_group("Sweep")
@export var sweep_range := 4.0
@export var sweep_half_angle := 1.35
@export var sweep_warning := 0.8
@export var sweep_multiplier := 1.7

@export_group("Slam")
@export var slam_range := 8.5
@export var slam_radius := 2.7
@export var slam_warning := 0.9
@export var slam_multiplier := 2.4
@export var slam_cooldown := 5.0

var state := State.WATCH
var state_time := 0.0
var calls_for_help := true

var _slam_wait := 2.0
var _recover_time := 1.0
var _landing := Vector3.ZERO
var _hits := {}
var _hinted := false
var _torso: Node3D
var _arm: Node3D
var _legs: Array[Node3D] = []
var _metal: Array[MeshInstance3D] = []
var _stride := 0.0
var _jolt := 0.0


func _ready() -> void:
	super()
	bar_height = 3.1
	friction = 40.0
	_build_model()


func _think(delta: float) -> void:
	state_time += delta
	_slam_wait = maxf(_slam_wait - delta, 0.0)
	var offset := _to_target()
	var distance := offset.length()
	match state:
		State.WATCH:
			if _sees_target() and distance < data.notice_range:
				Sfx.play(&"clang", global_position, 0.0, 0.5)
				_set_state(State.WALK)
		State.WALK:
			if not _sees_target():
				_set_state(State.WATCH)
				return
			_turn(offset, turn_speed, delta)
			if distance > sweep_range * 0.65:
				var step := _forward() * walk_speed * _pace()
				velocity.x = step.x
				velocity.z = step.z
			if state_time < 0.45:
				return
			if calls_for_help and health.ratio() < 0.5:
				calls_for_help = false
				Sfx.play(&"toll", global_position, 0.0, 1.6)
				_set_state(State.CALL)
			elif distance < sweep_range * 0.85 and _forward().angle_to(offset) < 0.6 and AttackTurns.request(self):
				_warn(global_position, sweep_range, sweep_half_angle)
				_disc.rotation.y = facing
				Sfx.play(&"tell", global_position, 2.0, 0.6)
				_set_state(State.SWEEP_WARN)
			elif distance > sweep_range and distance < slam_range and _slam_wait <= 0.0 and AttackTurns.request(self):
				_landing = _target.global_position
				_warn(_landing, slam_radius)
				Sfx.play(&"tell_heavy", global_position, 0.0, 1.1)
				_set_state(State.SLAM_WARN)
		State.SWEEP_WARN:
			_disc.set_progress(state_time / sweep_warning)
			if state_time >= sweep_warning:
				Sfx.play(&"swing", global_position, 4.0, 0.55)
				if distance < sweep_range and _forward().angle_to(offset) < sweep_half_angle:
					_target.hurtbox.receive(_make_hit(sweep_multiplier, offset.normalized() * 9.0, true))
				_recover(0.9)
		State.SLAM_WARN:
			if state_time < slam_warning - 0.25:
				_landing = _target.global_position
			_landing.y = global_position.y
			_face(_landing - global_position)
			_disc.move_to(_landing)
			_disc.set_progress(state_time / (slam_warning + LEAP_TIME))
			if state_time >= slam_warning:
				var leap := (_landing - global_position) / LEAP_TIME
				velocity = Vector3(leap.x, GRAVITY * LEAP_TIME * 0.5, leap.z)
				_set_state(State.LEAP)
		State.LEAP:
			if is_instance_valid(_disc):
				_disc.set_progress((slam_warning + state_time) / (slam_warning + LEAP_TIME))
			if (is_on_floor() and state_time > 0.15) or state_time > 1.2:
				_hits.clear()
				_slam_wait = slam_cooldown
				HitQuery.strike(self, global_position + Vector3.UP * 0.5, slam_radius, Hurtbox.Team.PLAYER, _make_hit(slam_multiplier, offset.normalized() * 10.0, true), _hits)
				Sfx.play(&"hit_big", global_position, 5.0, 0.6)
				Burst.spawn(get_parent(), global_position + Vector3.UP * 0.3, Color("b9c7b8"), 26, 8.0, 0.12)
				GameFeel.shake(0.45)
				_recover(1.3)
		State.CALL:
			if state_time > 1.1:
				_call()
				_set_state(State.WALK)
		State.RECOVER:
			if state_time >= _recover_time:
				_set_state(State.WALK)


## Speed changes from water and mood. The Twins override this.
func _pace() -> float:
	return _speed_scale()


func _call() -> void:
	var room := get_parent() as Arena
	if room == null:
		return
	for side: float in [-1.0, 1.0]:
		var spot := global_position + _forward().rotated(Vector3.UP, side * 1.5) * 2.5
		room.spawn_enemy(spot + Vector3.UP * 0.4)


func _recover(seconds: float) -> void:
	_recover_time = seconds
	_set_state(State.RECOVER)


func _set_state(next: State) -> void:
	if next not in [State.SWEEP_WARN, State.SLAM_WARN, State.LEAP]:
		_clear_warning()
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _has_friction() -> bool:
	return state != State.LEAP


func _guard_factor(hit: HitInfo) -> float:
	if composure.is_open or is_wet():
		return 1.0
	Sfx.play(&"clang", global_position, -2.0, 0.8)
	_jolt = 0.5
	if not _hinted:
		_hinted = true
		EventBus.notice.emit("Dry armour. Wet it.")
	return maxf(armour_share, 0.6) if hit.heavy else armour_share


func _react(_hit: HitInfo) -> void:
	_jolt = 1.0


func _interrupt() -> void:
	_recover(0.7)


func _on_wet_changed(wet: bool) -> void:
	for part in _metal:
		part.material_override = Toon.material(WET_PLATE if wet else PLATE, 0.0, 0.5)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 3.0, 0.75)
	GameFeel.hit_stop(0.15)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 1.5, Color("ffd98a"), 24, 7.0, 0.11)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.WALK)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _plate(parent: Node3D, mesh: Mesh, at: Vector3, degrees := Vector3.ZERO, scaled := Vector3.ONE) -> void:
	_metal.append(Toon.part(parent, mesh, PLATE, at, degrees, scaled))


func _build_model() -> void:
	var dark := Color("3a3f3c")
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.28 * side, 1.05, 0)
		model.add_child(hip)
		_plate(hip, Toon.cone(0.2, 0.17, 0.95), Vector3(0, -0.5, 0))
		_legs.append(hip)
	_torso = Node3D.new()
	_torso.position.y = 1.05
	model.add_child(_torso)
	_plate(_torso, Toon.cone(0.42, 0.62, 1.0), Vector3(0, 0.5, 0))
	Toon.part(_torso, Toon.cone(0.45, 0.46, 0.14), DungeonKit.TRIM, Vector3(0, 0.1, 0))
	_plate(_torso, Toon.sphere(0.3), Vector3(0, 1.28, 0), Vector3.ZERO, Vector3(1, 1.15, 1))
	Toon.part(_torso, Props.box_mesh(Vector3(0.42, 0.09, 0.12)), dark, Vector3(0, 1.3, -0.25))
	var gleam := Toon.part(_torso, Props.box_mesh(Vector3(0.3, 0.04, 0.13)), Color.WHITE, Vector3(0, 1.3, -0.26))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffe08a")
	gleam.material_override = glow
	Toon.part(_torso, Toon.cone(0.12, 0.0, 0.55), DungeonKit.TRIM, Vector3(0, 1.8, 0.05))
	for side: float in [-1.0, 1.0]:
		_plate(_torso, Toon.sphere(0.34), Vector3(0.68 * side, 0.95, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
	Toon.part(_torso, Toon.capsule(0.13, 0.95), dark, Vector3(-0.72, 0.5, 0))
	_arm = Node3D.new()
	_arm.position = Vector3(0.7, 0.9, 0)
	_torso.add_child(_arm)
	Toon.part(_arm, Toon.capsule(0.13, 0.95), dark, Vector3(0, -0.4, 0))
	_build_weapon(_arm)


func _build_weapon(hand: Node3D) -> void:
	Toon.part(hand, Toon.cone(0.055, 0.055, 3.2), Props.TIMBER, Vector3(0, -0.7, -0.9), Vector3(-90, 0, 0))
	Toon.part(hand, Toon.cone(0.0, 0.16, 0.6), DungeonKit.TRIM, Vector3(0, -0.7, -2.75), Vector3(90, 0, 0))
	Toon.part(hand, Props.box_mesh(Vector3(0.08, 0.75, 0.5)), DungeonKit.TRIM, Vector3(0, -0.95, -2.2))


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-12.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.0) if state != State.LEAP else 0.0
	_stride += delta * 7.0 * pace
	for i in 2:
		_legs[i].rotation.x = sin(_stride) * 0.5 * pace * (1.0 if i == 0 else -1.0)
	_jolt = maxf(_jolt - delta * 4.0, 0.0)
	var twist := 0.0
	var lean := 0.0
	var arm := 0.0
	var speed := 10.0
	match state:
		State.SWEEP_WARN:
			twist = -1.3
			arm = 0.35
		State.SLAM_WARN:
			lean = 0.25
			arm = 2.4
		State.LEAP: arm = 2.7
		State.RECOVER:
			speed = 22.0
			arm = 0.1
			twist = 1.1 if state_time < 0.35 and _slam_wait < slam_cooldown - 0.5 else 0.0
			lean = -0.2
		State.CALL: arm = 2.6
		State.OPEN:
			lean = -0.7
			arm = -0.3
	var blend := 1.0 - exp(-speed * delta)
	_torso.rotation.y = lerpf(_torso.rotation.y, twist, blend)
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, blend)
	_torso.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.08 * _jolt
	_arm.rotation.x = lerpf(_arm.rotation.x, arm, blend)
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
