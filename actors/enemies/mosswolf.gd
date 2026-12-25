class_name Mosswolf
extends Enemy
## Blind. It goes for the last thing it heard, so a sound thrown elsewhere sends it there.

signal woke

enum State { SLEEP, LISTEN, STALK, CROUCH, LEAP, RECOVER, FLINCH, OPEN, DEAD }

const FUR := Color("4f7a5a")
const PELT := Color("7f9a5a")
const LEAP_TIME := 0.4
const MEMORY := 5.0
## Close enough to smell.
const NOSE := 2.2

@export var run_speed := 6.4
@export var leap_range := 6.5
@export var leap_warning := 0.6
@export var leap_multiplier := 1.25

## Set before adding to the tree for a wolf that starts asleep.
var asleep := false
var state := State.LISTEN
var state_time := 0.0

var _heard := Vector3.ZERO
var _sure := 0.0
var _wait := 0.5
var _landing := Vector3.ZERO
var _hits := {}
var _side := 1.0
var _spine: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _stride := 0.0


func _ready() -> void:
	super()
	add_to_group(&"listeners")
	bar_height = 1.7
	_side = 1.0 if get_instance_id() % 2 else -1.0
	if asleep:
		state = State.SLEEP
	_build_model()


func hear(at: Vector3, reach: float) -> void:
	var gap := at.distance_to(global_position)
	if gap > reach or health.is_dead or state == State.OPEN:
		return
	# A sleeper needs something louder than a wolf that is already listening.
	if state == State.SLEEP:
		if gap < reach * 0.6:
			_wake(at)
		return
	_heard = at
	_sure = MEMORY


func _wake(at: Vector3) -> void:
	_heard = at
	_sure = MEMORY
	Sfx.play(&"howl", global_position, -2.0)
	_set_state(State.LISTEN)
	_wait = 0.7
	woke.emit()


func _think(delta: float) -> void:
	state_time += delta
	_wait = maxf(_wait - delta, 0.0)
	_sure = maxf(_sure - delta, 0.0)
	if state != State.SLEEP and _target_alive() and _to_target().length() < NOSE:
		_heard = _target.global_position
		_sure = maxf(_sure, 1.0)
	var offset := _heard - global_position
	offset.y = 0.0
	match state:
		State.LISTEN:
			if _sure > 0.0:
				_turn(offset, 9.0, delta)
				if _wait <= 0.0 and _target_alive():
					_set_state(State.STALK)
		State.STALK:
			if _sure <= 0.0 or not _target_alive():
				_set_state(State.LISTEN)
				return
			_turn(offset, 9.0, delta)
			var distance := offset.length()
			if distance < leap_range and _wait <= 0.0 and AttackTurns.request(self):
				_landing = _heard
				_set_state(State.CROUCH)
				_warn(_landing, 1.2)
				Sfx.play(&"growl", global_position, 0.0)
				return
			# Waiting wolves circle; others close in.
			var walk := offset.normalized()
			if distance < leap_range - 1.0:
				walk = walk.rotated(Vector3.UP, _side * 1.5)
			_run(walk, run_speed * (0.6 if distance < leap_range else 1.0))
		State.CROUCH:
			if state_time < leap_warning - 0.18 and _sure > 0.0:
				_landing = _heard
			_landing.y = global_position.y
			_turn(_landing - global_position, 12.0, delta)
			_disc.move_to(_landing)
			_disc.set_progress(state_time / leap_warning)
			if state_time >= leap_warning:
				_hits.clear()
				var leap := (_landing - global_position).limit_length(leap_range + 1.0) / LEAP_TIME
				velocity = leap * _speed_scale() + Vector3.UP * GRAVITY * LEAP_TIME * 0.5
				Sfx.play(&"swing", global_position, 0.0, 0.7)
				_set_state(State.LEAP)
		State.LEAP:
			HitQuery.strike(self, global_position + Vector3.UP * 0.6, 0.9, Hurtbox.Team.PLAYER, _make_hit(leap_multiplier, _forward() * 7.0), _hits)
			if (is_on_floor() and state_time > 0.12) or state_time > 1.2:
				_set_state(State.RECOVER)
		State.RECOVER:
			if state_time > 0.9:
				_wait = 0.8
				_set_state(State.LISTEN if _sure <= 0.0 else State.STALK)
		State.FLINCH:
			if state_time > 0.32:
				_set_state(State.STALK)


func _run(direction: Vector3, speed: float) -> void:
	var step := direction * speed * _speed_scale()
	velocity.x = step.x
	velocity.z = step.z


func _set_state(next: State) -> void:
	if state == State.CROUCH:
		_clear_warning()
	if next not in [State.CROUCH, State.LEAP]:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _has_friction() -> bool:
	return state != State.LEAP


func _react(hit: HitInfo) -> void:
	velocity.x = hit.knockback.x
	velocity.z = hit.knockback.z
	if hit.source:
		_heard = hit.source.global_position
		_sure = MEMORY
	if state == State.SLEEP:
		woke.emit()
	if state not in [State.OPEN, State.CROUCH, State.LEAP]:
		_set_state(State.FLINCH)


func _interrupt() -> void:
	if state == State.SLEEP:
		woke.emit()
	_set_state(State.FLINCH)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position)
	GameFeel.hit_stop(0.14)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.STALK)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _build_model() -> void:
	_spine = Node3D.new()
	_spine.position.y = 0.78
	model.add_child(_spine)
	Toon.part(_spine, Toon.capsule(0.33, 1.35), FUR, Vector3(0, 0, 0.05), Vector3(90, 0, 0), Vector3(0.9, 1, 1.05))
	for i in 7:
		Toon.part(_spine, Toon.cone(0.15, 0.0, 0.42), PELT, Vector3(0.1 * (i % 2 * 2 - 1), 0.3, -0.45 + i * 0.17), Vector3(38, 0, 0))
	Toon.part(_spine, Toon.cone(0.03, 0.17, 0.85), PELT, Vector3(0, 0.1, 0.95), Vector3(-65, 0, 0))
	_head = Node3D.new()
	_head.position = Vector3(0, 0.22, -0.75)
	_spine.add_child(_head)
	Toon.part(_head, Toon.sphere(0.27), FUR, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.9, 1.1))
	Toon.part(_head, Toon.cone(0.16, 0.08, 0.38), PELT, Vector3(0, -0.06, -0.34), Vector3(-90, 0, 0))
	# Moss has grown over where its eyes were.
	Toon.part(_head, Toon.sphere(0.2), Color("9cbf5f"), Vector3(0, 0.1, -0.14), Vector3.ZERO, Vector3(1.25, 0.45, 0.8))
	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(0.17 * side, 0.2, 0.05)
		_head.add_child(ear)
		Toon.part(ear, Toon.cone(0.13, 0.01, 0.52), FUR, Vector3(0, 0.22, 0), Vector3(0, 0, -14 * side), Vector3(1, 1, 0.45))
		_ears.append(ear)
		for end: float in [-0.48, 0.5]:
			var leg := Node3D.new()
			leg.position = Vector3(0.2 * side, -0.05, end)
			_spine.add_child(leg)
			Toon.part(leg, Toon.capsule(0.09, 0.75), FUR.darkened(0.15), Vector3(0, -0.36, 0))
			_legs.append(leg)


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-14.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / run_speed, 0.0, 1.2)
	_stride += delta * 13.0 * pace
	var height := 0.78
	var head := 0.0
	var ears := 0.2 * sin(Time.get_ticks_msec() * 0.005 + get_instance_id() % 9)
	var lean := 0.0
	match state:
		State.SLEEP:
			height = 0.34 + 0.02 * sin(Time.get_ticks_msec() * 0.002)
			head = -0.5
			ears = 0.9
		State.CROUCH:
			height = 0.55
			head = 0.3
			ears = -0.3
		State.LEAP: lean = 0.3
		State.OPEN:
			height = 0.4
			head = -0.6
			ears = 1.2
		State.DEAD: model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
	var blend := 1.0 - exp(-14.0 * delta)
	_spine.position.y = lerpf(_spine.position.y, height, blend)
	_spine.rotation.x = lerpf(_spine.rotation.x, lean, blend)
	_head.rotation.x = lerpf(_head.rotation.x, head, blend)
	for i in 2:
		_ears[i].rotation.x = lerpf(_ears[i].rotation.x, ears, blend)
	for i in 4:
		var folded := 1.3 if height < 0.5 else 0.0
		_legs[i].rotation.x = sin(_stride + (0.0 if i % 2 else 2.6)) * 0.8 * pace + folded * (1.0 if i % 2 else -1.0)
