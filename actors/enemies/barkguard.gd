class_name Barkguard
extends Enemy
## A guardian of living wood. Look away and it is only a tree, too hard to hurt and mending.
## Keep it in view, get behind its shield, or set it alight.

enum State { TREE, WAKE, WALK, SLAM, RECOVER, FLINCH, OPEN, DEAD }

const BARK := Color("6d5544")
const LEAVES := Color("5f9a45")

@export var walk_speed := 2.3
@export var slam_range := 3.6
@export var slam_half_angle := 0.8
@export var slam_warning := 0.95
@export var slam_multiplier := 2.3
## Out of view for this long before it turns to wood.
@export var forget_time := 0.7

var state := State.TREE
var state_time := 0.0
var unseen := 0.0
## False while its shield burns.
var shielded := true

var _burnt := 0.0
var _wait := 0.6
var _trunk: Node3D
var _shield: Node3D
var _arm: Node3D
var _legs: Array[Node3D] = []
var _crown: Node3D
var _stride := 0.0


func _ready() -> void:
	super()
	bar_height = 2.9
	is_heavy = true
	burn_scale = 2.0
	_build_model()


func is_watched() -> bool:
	if _target == null:
		return false
	if _to_target().length() < 1.8:
		return true
	var rig := _target.camera_rig
	if rig == null:
		return true
	var towards := (global_position + Vector3.UP * 1.3 - rig.camera.global_position).normalized()
	return (-rig.camera.global_basis.z).angle_to(towards) < 0.72


func _think(delta: float) -> void:
	state_time += delta
	_wait = maxf(_wait - delta, 0.0)
	_burnt = maxf(_burnt - delta, 0.0)
	if not shielded and _burnt <= 0.0:
		shielded = true
	var offset := _to_target()
	var distance := offset.length()
	unseen = 0.0 if is_watched() else unseen + delta
	if unseen > forget_time and state in [State.WALK, State.RECOVER, State.WAKE]:
		_set_state(State.TREE)
	match state:
		State.TREE:
			health.heal(health.maximum * 0.03 * delta)
			if unseen <= 0.0 and distance < data.notice_range and _target_alive():
				Sfx.play(&"crack", global_position)
				_set_state(State.WAKE)
		State.WAKE:
			if state_time > 0.55:
				_set_state(State.WALK)
		State.WALK:
			if not _target_alive():
				return
			_turn(offset, 2.6, delta)
			if distance < slam_range - 0.5 and _wait <= 0.0 and AttackTurns.request(self):
				_set_state(State.SLAM)
				_warn(global_position, slam_range, slam_half_angle)
				Sfx.play(&"tell_heavy", global_position, 0.0, 0.8)
			elif distance > 1.9:
				var step := _forward() * walk_speed * _speed_scale()
				velocity.x = step.x
				velocity.z = step.z
		State.SLAM:
			if state_time < slam_warning - 0.35:
				_turn(offset, 3.0, delta)
			_disc.move_to(global_position)
			_disc.rotation.y = facing
			_disc.set_progress(state_time / slam_warning)
			if state_time >= slam_warning:
				Sfx.play(&"hit_big", global_position, 2.0, 0.7)
				GameFeel.shake(0.35)
				Burst.spawn(get_parent(), global_position + _forward() * 2.0, Color("a58a6a"), 22, 6.0, 0.12)
				if distance < slam_range and _forward().angle_to(offset) < slam_half_angle:
					_target.hurtbox.receive(_make_hit(slam_multiplier, offset.normalized() * 10.0, true))
				_wait = 1.0
				_set_state(State.RECOVER)
		State.RECOVER:
			if state_time > 1.2:
				_set_state(State.WALK)
		State.FLINCH:
			if state_time > 0.35:
				_set_state(State.WALK)


func _guard_factor(hit: HitInfo) -> float:
	if state == State.OPEN:
		return 1.0
	if state == State.TREE:
		return 0.1
	if not shielded or hit.source == null:
		return 1.0
	var towards := hit.source.global_position - global_position
	towards.y = 0.0
	return 0.2 if _forward().angle_to(towards) < 1.0 else 1.0


func _on_ignited() -> void:
	shielded = false
	_burnt = 7.0
	EventBus.notice.emit("Its shield is burning")
	if state == State.TREE:
		_set_state(State.WAKE)


func _set_state(next: State) -> void:
	if state == State.SLAM:
		_clear_warning()
	if next != State.SLAM:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _react(_hit: HitInfo) -> void:
	if state in [State.WALK, State.RECOVER]:
		_set_state(State.FLINCH)


func _interrupt() -> void:
	_set_state(State.FLINCH)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 0.0, 0.8)
	GameFeel.hit_stop(0.14)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.WALK)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _build_model() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.3 * side, 0.75, 0)
		model.add_child(leg)
		Toon.part(leg, Toon.cone(0.26, 0.17, 0.85), BARK.darkened(0.12), Vector3(0, -0.36, 0))
		_legs.append(leg)
	_trunk = Node3D.new()
	_trunk.position.y = 0.7
	model.add_child(_trunk)
	Toon.part(_trunk, Toon.cone(0.55, 0.42, 1.6), BARK, Vector3(0, 0.75, 0))
	Toon.part(_trunk, Toon.sphere(0.2), Color("2a2028"), Vector3(0, 1.15, -0.36), Vector3.ZERO, Vector3(1.3, 0.55, 0.6))
	for side: float in [-1.0, 1.0]:
		Toon.part(_trunk, Toon.sphere(0.055), Color("ffe08a"), Vector3(0.12 * side, 1.16, -0.47))
	_crown = Node3D.new()
	_crown.position.y = 1.65
	_trunk.add_child(_crown)
	for i in 5:
		var angle := TAU * i / 5.0
		Toon.part(_crown, Toon.sphere(0.42), LEAVES.lightened(0.08 * (i % 3)), Vector3(cos(angle) * 0.38, 0.12 * (i % 2), sin(angle) * 0.38))
	_shield = Node3D.new()
	_shield.position = Vector3(-0.35, 0.7, -0.5)
	_trunk.add_child(_shield)
	Toon.part(_shield, Toon.cone(0.72, 0.72, 0.16), BARK.lightened(0.18), Vector3.ZERO, Vector3(90, 0, 0))
	Toon.part(_shield, Toon.cone(0.42, 0.42, 0.2), Color("c9a878"), Vector3(0, 0, -0.02), Vector3(90, 0, 0))
	_arm = Node3D.new()
	_arm.position = Vector3(0.55, 1.1, 0)
	_trunk.add_child(_arm)
	Toon.part(_arm, Toon.cone(0.3, 0.14, 1.4), BARK, Vector3(0, -0.65, 0))


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-10.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.0)
	_stride += delta * 6.0 * pace
	_legs[0].rotation.x = sin(_stride) * 0.5 * pace
	_legs[1].rotation.x = -sin(_stride) * 0.5 * pace
	var arm := 0.2
	var lean := 0.0
	var crown := Vector3.ONE * 0.75
	match state:
		State.TREE: crown = Vector3(1.9, 1.7, 1.9)
		State.SLAM: arm = 2.9 * minf(state_time / 0.4, 1.0)
		State.RECOVER:
			arm = -0.5 if state_time < 0.4 else 0.2
			lean = -0.4 if state_time < 0.4 else 0.0
		State.OPEN: lean = -0.7
	var blend := 1.0 - exp(-14.0 * delta)
	_arm.rotation.x = lerpf(_arm.rotation.x, arm, blend)
	_trunk.rotation.x = lerpf(_trunk.rotation.x, lean, blend)
	_crown.scale = _crown.scale.lerp(crown, blend)
	_shield.visible = shielded
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
