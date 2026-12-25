class_name HushOwl
extends Enemy
## Hunts in the dark by sound alone. It strikes where the last noise was, and has to land to do it.

enum State { HOVER, AIM, SWOOP, GROUNDED, RISE, SCREECH, OPEN, DEAD }

const DOWN := Color("6f6a86")
const PALE := Color("d9d2e6")
const HEIGHT := 4.4
const PATIENCE := 6.0

@export var aim_time := 0.95
@export var swoop_time := 0.38
@export var swoop_radius := 2.3
@export var swoop_multiplier := 2.2
@export var grounded_time := 2.0

## The middle of the room it circles.
var roost := Vector3.ZERO
var state := State.HOVER
var state_time := 0.0

var _heard := Vector3.ZERO
var _has_heard := false
var _quiet := 0.0
var _wait := 2.0
var _from := Vector3.ZERO
var _angle := 0.0
var _wings: Array[Node3D] = []
var _head: Node3D


func _ready() -> void:
	super()
	add_to_group(&"listeners")
	is_heavy = true
	bar_height = 2.2
	roost = global_position
	_build_model()


func hear(at: Vector3, reach: float) -> void:
	# Walking pace is too soft even for an owl.
	if reach < 5.0 or state not in [State.HOVER, State.RISE] or absf(at.y - roost.y) > 4.0:
		return
	if at.distance_to(global_position) < reach * 2.2:
		_heard = at
		_has_heard = true
		_quiet = 0.0


func _think(delta: float) -> void:
	state_time += delta
	_wait = maxf(_wait - delta, 0.0)
	var offset := _to_target()
	match state:
		State.HOVER:
			_quiet += delta
			_angle += delta * 0.7
			_fly_to(roost + Vector3(cos(_angle) * 6.0, HEIGHT, sin(_angle) * 5.0), 5.0, delta)
			if _wait > 0.0 or not _target_alive():
				return
			if _has_heard:
				_begin_aim()
			elif _quiet > PATIENCE:
				# Too quiet. It calls out, and listens to what the walls say back.
				Sfx.play(&"tell_heavy", global_position, 4.0, 1.5)
				_set_state(State.SCREECH)
		State.SCREECH:
			_fly_to(roost + Vector3.UP * HEIGHT, 5.0, delta)
			if state_time > 1.0:
				Sfx.play(&"howl", global_position, 6.0, 1.6)
				Shockwave.spawn(get_parent(), roost, _make_hit(1.0), 14.0)
				_heard = _target.global_position
				_has_heard = true
				_wait = 1.4
				_quiet = 0.0
				_set_state(State.HOVER)
		State.AIM:
			velocity = Vector3.UP * GRAVITY * delta
			_turn(_heard - global_position, 9.0, delta)
			_disc.set_progress(state_time / aim_time)
			if state_time >= aim_time:
				_from = global_position
				Sfx.play(&"wind", global_position, 4.0, 1.4)
				_set_state(State.SWOOP)
		State.SWOOP:
			# A straight dive. Moving it by hand keeps it on the marked circle.
			velocity = Vector3.UP * GRAVITY * delta
			global_position = _from.lerp(_heard + Vector3.UP * 0.1, minf(state_time / swoop_time, 1.0))
			if state_time >= swoop_time:
				_clear_warning()
				HitQuery.strike(self, _heard + Vector3.UP * 0.7, swoop_radius, Hurtbox.Team.PLAYER, _make_hit(swoop_multiplier, offset.normalized() * 9.0, true), {}, false)
				Burst.spawn(get_parent(), _heard + Vector3.UP * 0.4, PALE, 26, 7.0, 0.12)
				Sfx.play(&"hit_big", _heard, 3.0, 0.8)
				GameFeel.shake(0.35)
				_has_heard = false
				_set_state(State.GROUNDED)
		State.GROUNDED:
			if state_time > grounded_time:
				_set_state(State.RISE)
		State.RISE:
			_fly_to(Vector3(global_position.x, roost.y + HEIGHT, global_position.z), 7.0, delta)
			if global_position.y > roost.y + HEIGHT - 0.6 or state_time > 2.0:
				_wait = 1.2
				_set_state(State.HOVER)


func _begin_aim() -> void:
	_heard.y = roost.y
	_set_state(State.AIM)
	_warn(_heard, swoop_radius)
	Sfx.play(&"tell", global_position, 3.0, 0.8)


func _fly_to(goal: Vector3, speed: float, delta: float) -> void:
	velocity = (goal - global_position).limit_length(1.0) * speed + Vector3.UP * GRAVITY * delta
	_turn(velocity, 4.0, delta)


func _has_friction() -> bool:
	return state in [State.GROUNDED, State.OPEN]


func _set_state(next: State) -> void:
	if state in [State.AIM, State.SWOOP]:
		_clear_warning()
	state = next
	state_time = 0.0


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 2.0)
	GameFeel.hit_stop(0.16)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.RISE)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _build_model() -> void:
	Toon.part(model, Toon.sphere(0.75), DOWN, Vector3(0, 1.0, 0), Vector3.ZERO, Vector3(1, 1.2, 0.95))
	Toon.part(model, Toon.sphere(0.6), PALE, Vector3(0, 0.95, -0.25), Vector3.ZERO, Vector3(0.85, 1.05, 0.8))
	_head = Node3D.new()
	_head.position.y = 1.85
	model.add_child(_head)
	Toon.part(_head, Toon.sphere(0.55), DOWN, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.9, 1))
	# A great flat face like a listening dish, with shut eyes.
	Toon.part(_head, Toon.cone(0.5, 0.44, 0.12), PALE, Vector3(0, 0, -0.45), Vector3(90, 0, 0))
	Toon.part(_head, Toon.cone(0.09, 0.0, 0.26), Color("e0a54e"), Vector3(0, -0.05, -0.62), Vector3(-120, 0, 0))
	for side: float in [-1.0, 1.0]:
		Toon.part(_head, Props.box_mesh(Vector3(0.2, 0.035, 0.05)), Color("3b2f63"), Vector3(0.2 * side, 0.08, -0.53), Vector3(0, 0, 12 * side))
		Toon.part(_head, Toon.cone(0.14, 0.0, 0.5), DOWN, Vector3(0.36 * side, 0.5, 0), Vector3(0, 0, -20 * side))
		var wing := Node3D.new()
		wing.position = Vector3(0.6 * side, 1.35, 0)
		model.add_child(wing)
		for i in 4:
			Toon.part(wing, Toon.sphere(0.5), DOWN.lightened(0.06 * i), Vector3((0.4 + i * 0.42) * side, -0.05 * i, 0.12 * i), Vector3.ZERO, Vector3(1, 0.16, 0.95 - 0.1 * i))
		_wings.append(wing)


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-10.0 * delta))
	var flap := sin(Time.get_ticks_msec() * 0.009) * 0.55
	var tilt := 0.0
	match state:
		State.AIM: flap = sin(Time.get_ticks_msec() * 0.02) * 0.3 + 0.4
		State.SWOOP:
			flap = 0.9
			tilt = -0.6
		State.GROUNDED: flap = -0.9
		State.OPEN:
			flap = -1.2
			tilt = 0.5
	for i in 2:
		_wings[i].rotation.z = lerpf(_wings[i].rotation.z, flap * (1.0 if i == 1 else -1.0), 1.0 - exp(-16.0 * delta))
	model.rotation.x = lerpf(model.rotation.x, tilt, 1.0 - exp(-12.0 * delta))
	_head.rotation.z = 0.35 * sin(Time.get_ticks_msec() * 0.0016)
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
