class_name Sporecap
extends Enemy
## A walking fungus that keeps its friends alive. Up close it bursts.

enum State { WATCH, KEEP, SOW, PUFF, FLINCH, OPEN, DEAD }

const CAP := Color("f08a4b")

@export var walk_speed := 2.8
@export var sow_time := 1.1
@export var sow_rest := 6.0
@export var puff_warning := 0.9
@export var puff_radius := 2.8
@export var puff_multiplier := 1.7

var state := State.WATCH
var state_time := 0.0

var _rest := 1.5
var _puff_rest := 0.0
var _friend: Enemy
var _cap: Node3D
var _feet: Array[Node3D] = []
var _stride := 0.0


func _ready() -> void:
	super()
	bar_height = 1.9
	burn_scale = 1.8
	_build_model()


func _think(delta: float) -> void:
	state_time += delta
	_rest = maxf(_rest - delta, 0.0)
	_puff_rest = maxf(_puff_rest - delta, 0.0)
	var offset := _to_target()
	var distance := offset.length()
	match state:
		State.WATCH:
			if _sees_target() and distance < data.notice_range:
				_set_state(State.KEEP)
		State.KEEP:
			if not _target_alive():
				_set_state(State.WATCH)
				return
			_turn(offset, 6.0, delta)
			if distance < puff_radius - 0.3 and _puff_rest <= 0.0 and AttackTurns.request(self):
				_set_state(State.PUFF)
				_warn(global_position, puff_radius)
				Sfx.play(&"tell_heavy", global_position)
				return
			if _rest <= 0.0:
				_friend = _neediest()
				if _friend:
					Sfx.play(&"pop", global_position, 0.0, 0.6)
					_set_state(State.SOW)
					return
				_rest = 0.8
			# Stay behind the others, but not out of sight.
			var walk := -offset.normalized() if distance < 7.0 else (offset.normalized() if distance > 11.0 else Vector3.ZERO)
			walk *= walk_speed * _speed_scale()
			if walk != Vector3.ZERO:
				velocity.x = walk.x
				velocity.z = walk.z
		State.SOW:
			if state_time >= sow_time:
				if is_instance_valid(_friend) and not _friend.health.is_dead:
					SporeCloud.spawn(get_parent(), _friend.global_position)
					Burst.spawn(get_parent(), global_position + Vector3.UP * 1.4, Color("f3b266"), 16, 5.0, 0.1)
				_rest = sow_rest
				_set_state(State.KEEP)
		State.PUFF:
			_disc.move_to(global_position)
			_disc.set_progress(state_time / puff_warning)
			if state_time >= puff_warning:
				HitQuery.strike(self, global_position + Vector3.UP * 0.6, puff_radius, Hurtbox.Team.PLAYER, _make_hit(puff_multiplier, offset.normalized() * 9.0, true), {})
				Burst.spawn(get_parent(), global_position + Vector3.UP * 0.8, Color("f3b266"), 34, 8.0, 0.14)
				Sfx.play(&"pop", global_position, 4.0, 0.5)
				_puff_rest = 4.0
				_set_state(State.KEEP)
		State.FLINCH:
			if state_time > 0.4:
				_set_state(State.KEEP)


## Someone hurt nearby, worst first. Itself last.
func _neediest() -> Enemy:
	var best: Enemy = null
	var worst := 0.92
	for other: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if other == self or other.global_position.distance_to(global_position) > 14.0:
			continue
		if other.health.ratio() < worst:
			worst = other.health.ratio()
			best = other
	return best if best or health.ratio() > 0.6 else self


func _set_state(next: State) -> void:
	if state == State.PUFF:
		_clear_warning()
	if next != State.PUFF:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _react(hit: HitInfo) -> void:
	velocity.x = hit.knockback.x
	velocity.z = hit.knockback.z
	if state not in [State.OPEN, State.PUFF]:
		_set_state(State.FLINCH)


func _interrupt() -> void:
	_set_state(State.FLINCH)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.KEEP)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _build_model() -> void:
	Toon.part(model, Toon.cone(0.34, 0.24, 0.95), Color("eadcc0"), Vector3(0, 0.62, 0))
	for side: float in [-1.0, 1.0]:
		Toon.part(model, Toon.sphere(0.06), Color("20263a"), Vector3(0.12 * side, 0.82, -0.25), Vector3.ZERO, Vector3(0.8, 1.3, 0.5))
		var foot := Node3D.new()
		foot.position = Vector3(0.17 * side, 0.18, 0)
		model.add_child(foot)
		Toon.part(foot, Toon.sphere(0.17), Color("c8b48e"), Vector3(0, -0.06, -0.04), Vector3.ZERO, Vector3(1, 0.7, 1.3))
		_feet.append(foot)
	_cap = Node3D.new()
	_cap.position.y = 1.12
	model.add_child(_cap)
	Toon.part(_cap, Toon.sphere(0.72), CAP, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 0.55, 1))
	Toon.part(_cap, Toon.cone(0.7, 0.62, 0.1), Color("f7d3a8"), Vector3(0, 0.0, 0))
	for i in 7:
		var angle := TAU * i / 7.0
		Toon.part(_cap, Toon.sphere(0.1), Color("fbe7c6"), Vector3(cos(angle) * 0.46, 0.38, sin(angle) * 0.46))


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-12.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.0)
	_stride += delta * 10.0 * pace
	_feet[0].position.z = sin(_stride) * 0.2 * pace
	_feet[1].position.z = -sin(_stride) * 0.2 * pace
	var swell := Vector3.ONE
	match state:
		State.SOW: swell = Vector3(1.0, 1.0 + 0.5 * absf(sin(state_time * 9.0)), 1.0)
		State.PUFF: swell = Vector3.ONE * (1.0 + 0.5 * state_time / puff_warning)
		State.OPEN: swell = Vector3(1.15, 0.5, 1.15)
	_cap.scale = _cap.scale.lerp(swell, 1.0 - exp(-14.0 * delta))
	_cap.rotation.z = 0.1 * sin(_stride)
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
