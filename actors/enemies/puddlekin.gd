class_name Puddlekin
extends Enemy
## A water blob that hoards lost things. A quick pounce, and a wide splash up close.

enum State { IDLE, NOTICE, CHASE, POUNCE_WARN, POUNCE, SPLASH_WARN, RECOVER, FLINCH, OPEN, DEAD }

const WATER := Color("49b6e6")
const WET_WATER := Color("2b83c4")
const POUNCE_TIME := 0.42
## The landing spot stops tracking this long before the leap, so a late dodge works.
const AIM_LOCK := 0.16

@export var hop_speed := 4.2

@export_group("Pounce")
@export var pounce_range := 4.6
@export var pounce_warning := 0.55
@export var pounce_multiplier := 1.0
@export var pounce_recovery := 0.8

@export_group("Splash")
@export var splash_trigger := 2.4
@export var splash_radius := 2.7
@export var splash_warning := 0.95
@export var splash_multiplier := 2.9
@export var splash_recovery := 1.2
@export var splash_cooldown := 5.0

var state := State.IDLE
var state_time := 0.0

var _wait := 0.0
var _splash_wait := 2.0
var _landing := Vector3.ZERO
var _hits := {}
var _recover_time := 0.8
var _squash := 1.0
var _squash_speed := 0.0
var _body: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _was_grounded := true


func _ready() -> void:
	super()
	_build_model()


func _think(delta: float) -> void:
	state_time += delta
	_splash_wait = maxf(_splash_wait - delta, 0.0)
	if is_on_floor() and not _was_grounded:
		_squash_speed = -7.0
	_was_grounded = is_on_floor()
	var offset := _to_target()
	var distance := offset.length()

	match state:
		State.IDLE:
			if _sees_target() and distance < data.notice_range:
				_face(offset)
				_squash_speed = 6.0
				Sfx.play(&"pop", global_position, -4.0)
				_set_state(State.NOTICE)
		State.NOTICE:
			if state_time > 0.45:
				_set_state(State.CHASE)
		State.CHASE:
			if not _sees_target():
				_set_state(State.IDLE)
				return
			_face(offset)
			_wait -= delta
			if not is_on_floor() or _wait > 0.0:
				return
			if distance < data.notice_range and distance < pounce_range and AttackTurns.request(self):
				if distance < splash_trigger and _splash_wait <= 0.0:
					_warn(global_position, splash_radius)
					Sfx.play(&"tell_heavy", global_position)
					_set_state(State.SPLASH_WARN)
				else:
					_landing = _target.global_position
					_warn(_landing, 1.0)
					Sfx.play(&"tell", global_position)
					_set_state(State.POUNCE_WARN)
			elif distance < pounce_range:
				# Someone else is attacking: circle instead.
				var side := 1.0 if get_instance_id() % 2 else -1.0
				_hop(offset.normalized().rotated(Vector3.UP, side * 1.7) * hop_speed * 0.6, 3.8)
				_wait = 0.7
			else:
				_hop(offset.normalized() * hop_speed * _speed_scale(), 4.6)
				_wait = 0.62
		State.POUNCE_WARN:
			_face(_landing - global_position)
			if state_time < pounce_warning - AIM_LOCK:
				_landing = _target.global_position
			_landing.y = global_position.y
			_disc.move_to(_landing)
			_disc.set_progress(state_time / pounce_warning)
			if state_time >= pounce_warning:
				_hits.clear()
				var leap := (_landing - global_position).limit_length(pounce_range + 1.5) / POUNCE_TIME
				_hop(leap * _speed_scale(), GRAVITY * POUNCE_TIME * 0.5)
				_set_state(State.POUNCE)
		State.POUNCE:
			var hit := _make_hit(pounce_multiplier, _forward() * 6.0)
			HitQuery.strike(self, global_position + Vector3.UP * 0.5, 0.75, Hurtbox.Team.PLAYER, hit, _hits)
			if (is_on_floor() and state_time > 0.1) or state_time > 1.5:
				Sfx.play(&"hit", global_position, -10.0, 0.7)
				_recover(pounce_recovery)
		State.SPLASH_WARN:
			_disc.move_to(global_position)
			_disc.set_progress(state_time / splash_warning)
			if state_time >= splash_warning:
				_splash()
		State.RECOVER:
			if state_time >= _recover_time:
				_wait = 0.25
				_set_state(State.CHASE)
		State.FLINCH:
			if state_time >= 0.3:
				_wait = 0.15
				_set_state(State.CHASE)


func _splash() -> void:
	_hits.clear()
	var hit := _make_hit(splash_multiplier, _to_target().normalized() * 11.0, true)
	HitQuery.strike(self, global_position + Vector3.UP * 0.5, splash_radius, Hurtbox.Team.PLAYER, hit, _hits)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 0.4, Color("bfeaff"), 34, 9.0, 0.14)
	Sfx.play(&"splash", global_position, 3.0)
	GameFeel.shake(0.3)
	_squash_speed = 12.0
	_splash_wait = splash_cooldown
	_recover(splash_recovery)


func _recover(seconds: float) -> void:
	_recover_time = seconds
	_set_state(State.RECOVER)


func _set_state(next: State) -> void:
	if state in [State.POUNCE_WARN, State.SPLASH_WARN]:
		_clear_warning()
	if next in [State.IDLE, State.CHASE, State.RECOVER, State.FLINCH, State.OPEN]:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _hop(flat: Vector3, up: float) -> void:
	velocity = Vector3(flat.x, up, flat.z)
	_squash_speed = 7.0


func _has_friction() -> bool:
	return state != State.POUNCE


func _react(hit: HitInfo) -> void:
	_squash_speed = -9.0
	velocity.x = hit.knockback.x
	velocity.z = hit.knockback.z
	# A committed attack is not interrupted by light hits, only by an Opening.
	if state in [State.IDLE, State.NOTICE, State.CHASE, State.RECOVER, State.FLINCH]:
		_set_state(State.FLINCH)


func _interrupt() -> void:
	_set_state(State.FLINCH)


func _on_wet_changed(wet: bool) -> void:
	_body.material_override = Toon.material(WET_WATER if wet else WATER, 0.0, 0.6)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 0.8, Color("ffd98a"), 20, 6.0, 0.1)
	GameFeel.hit_stop(0.14)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.CHASE)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


# --- Look -------------------------------------------------------------------

func _build_model() -> void:
	_body = Toon.part(model, Toon.sphere(0.55), WATER, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1, 0.92, 1))
	_body.material_override = Toon.material(WATER, 0.0, 0.6)
	Toon.part(model, Toon.cone(0.62, 0.45, 0.16), Color("8fd9f5"), Vector3(0, 0.08, 0))
	for side: float in [-1.0, 1.0]:
		_eyes.append(Toon.part(model, Toon.sphere(0.075), Color("16233f"), Vector3(0.19 * side, 0.56, -0.48), Vector3.ZERO, Vector3(0.8, 1.35, 0.5)))
	# The lost object it hoards: somebody's kettle, worn as a hat.
	var kettle := Node3D.new()
	kettle.position = Vector3(0.08, 1.02, 0.05)
	kettle.rotation_degrees = Vector3(6, 25, -14)
	model.add_child(kettle)
	var bronze := Color("c9803f")
	Toon.part(kettle, Toon.cone(0.24, 0.17, 0.24), bronze)
	Toon.part(kettle, Toon.cone(0.13, 0.05, 0.08), bronze, Vector3(0, 0.15, 0))
	Toon.part(kettle, Toon.sphere(0.04), Color("6b3e22"), Vector3(0, 0.21, 0))
	Toon.part(kettle, Toon.cone(0.05, 0.03, 0.24), bronze, Vector3(0.25, 0.03, 0), Vector3(0, 0, -50))


func _animate(delta: float) -> void:
	# A spring drives the squash, so every hop and hit wobbles.
	var rest := 1.0
	match state:
		State.POUNCE_WARN: rest = 0.62
		State.SPLASH_WARN: rest = 1.0 + 0.45 * state_time / splash_warning
		State.OPEN: rest = 0.55
		State.DEAD: rest = 0.0
	delta = minf(delta, 0.033)
	_squash_speed += ((rest - _squash) * 260.0 - _squash_speed * 13.0) * delta
	_squash = clampf(_squash + _squash_speed * delta, 0.02, 1.8)
	var wide := 1.0 / sqrt(maxf(_squash, 0.3))
	model.scale = Vector3(wide, _squash, wide) if state != State.DEAD else Vector3.ONE * maxf(_squash, 0.02)
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-14.0 * delta))
	model.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.16 if state == State.OPEN else 0.0
	for eye in _eyes:
		eye.scale.y = lerpf(eye.scale.y, 0.35 if state == State.OPEN else 1.35, 1.0 - exp(-20.0 * delta))
