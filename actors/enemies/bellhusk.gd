class_name Bellhusk
extends Enemy
## A walking bell that guards. Hits from the front ring off it. Get behind it, use a heavy
## attack, or shock it while it is wet.

enum State { WATCH, WALK, BASH_WARN, BASH, RING_WARN, RECOVER, OPEN, DEAD }

const BRONZE := Color("8a9a5b")
const WET_BRONZE := Color("5d8a86")

@export var walk_speed := 2.3
@export var turn_speed := 2.0
@export_range(0.0, 180.0) var guard_half_angle := 65.0
@export var guard_share := 0.15

@export_group("Bash")
@export var bash_range := 2.6
@export var bash_warning := 0.6
@export var bash_multiplier := 1.3

@export_group("Ring")
@export var ring_radius := 3.4
@export var ring_warning := 1.0
@export var ring_multiplier := 2.4
@export var ring_cooldown := 7.0

var state := State.WATCH
var state_time := 0.0

var _ring_wait := 3.0
var _recover_time := 1.0
var _hits := {}
var _shell: Node3D
var _legs: Array[Node3D] = []
var _metal: Array[MeshInstance3D] = []
var _stride := 0.0
var _shake := 0.0


func _ready() -> void:
	super()
	bar_height = 2.15
	friction = 40.0
	_build_model()


func _think(delta: float) -> void:
	state_time += delta
	_ring_wait = maxf(_ring_wait - delta, 0.0)
	var offset := _to_target()
	var distance := offset.length()

	match state:
		State.WATCH:
			if _sees_target() and distance < data.notice_range:
				Sfx.play(&"clang", global_position, -6.0, 0.7)
				_set_state(State.WALK)
		State.WALK:
			if not _sees_target():
				_set_state(State.WATCH)
				return
			_turn(offset, turn_speed, delta)
			if distance > bash_range * 0.8:
				var step := _forward() * walk_speed * _speed_scale()
				velocity.x = step.x
				velocity.z = step.z
			if state_time < 0.5:
				return
			if distance < ring_radius * 0.9 and _ring_wait <= 0.0 and AttackTurns.request(self):
				_warn(global_position, ring_radius)
				Sfx.play(&"tell_heavy", global_position, 0.0, 1.2)
				_set_state(State.RING_WARN)
			elif distance < bash_range and _forward().angle_to(offset) < 0.5 and AttackTurns.request(self):
				_warn(global_position, bash_range + 0.6, 0.6)
				_disc.rotation.y = facing
				Sfx.play(&"tell", global_position, 0.0, 0.7)
				_set_state(State.BASH_WARN)
		State.BASH_WARN:
			_disc.set_progress(state_time / bash_warning)
			if state_time >= bash_warning:
				_hits.clear()
				velocity = _forward() * 9.0
				Sfx.play(&"swing", global_position, 0.0, 0.6)
				_set_state(State.BASH)
		State.BASH:
			var hit := _make_hit(bash_multiplier, _forward() * 9.0)
			HitQuery.strike(self, global_position + Vector3.UP * 0.8 + _forward() * 0.9, 0.95, Hurtbox.Team.PLAYER, hit, _hits)
			if state_time > 0.22:
				_recover(0.9)
		State.RING_WARN:
			_disc.move_to(global_position)
			_disc.set_progress(state_time / ring_warning)
			_shake = state_time / ring_warning
			if state_time >= ring_warning:
				_hits.clear()
				_ring_wait = ring_cooldown
				var hit := _make_hit(ring_multiplier, offset.normalized() * 10.0, true)
				HitQuery.strike(self, global_position + Vector3.UP * 0.8, ring_radius, Hurtbox.Team.PLAYER, hit, _hits)
				Sfx.play(&"toll", global_position, 0.0, 1.9)
				Burst.spawn(get_parent(), global_position + Vector3.UP * 0.6, Color("d8c98a"), 26, 9.0, 0.1)
				GameFeel.shake(0.35)
				_recover(1.4)
		State.RECOVER:
			if state_time >= _recover_time:
				_set_state(State.WALK)


func _recover(seconds: float) -> void:
	_recover_time = seconds
	_set_state(State.RECOVER)


func _set_state(next: State) -> void:
	if state in [State.BASH_WARN, State.RING_WARN]:
		_clear_warning()
	if next in [State.WATCH, State.WALK, State.RECOVER, State.OPEN]:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _guard_factor(hit: HitInfo) -> float:
	if composure.is_open or state == State.RECOVER or hit.source == null:
		return 1.0
	if hit.heavy or (hit.from_volt and is_wet()):
		return 1.0
	var towards := hit.source.global_position - global_position
	towards.y = 0.0
	if _forward().angle_to(towards) > deg_to_rad(guard_half_angle):
		return 1.0
	Sfx.play(&"clang", global_position)
	_shake = 0.6
	return guard_share


func _react(hit: HitInfo) -> void:
	_shake = 1.0
	velocity.x = hit.knockback.x * 0.35
	velocity.z = hit.knockback.z * 0.35


func _interrupt() -> void:
	_recover(0.7)


func _on_wet_changed(wet: bool) -> void:
	for part in _metal:
		part.material_override = Toon.material(WET_BRONZE if wet else BRONZE, 0.0, 0.5)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 2.0, 0.8)
	GameFeel.hit_stop(0.14)
	Burst.spawn(get_parent(), global_position + Vector3.UP, Color("ffd98a"), 20, 6.0, 0.1)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.WALK)


func _fall() -> void:
	super()
	_set_state(State.DEAD)
	Sfx.play(&"toll", global_position, -4.0, 2.4)


func _build_model() -> void:
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.24 * side, 0.55, 0)
		model.add_child(hip)
		Toon.part(hip, Toon.capsule(0.06, 0.55), Color("4a4438"), Vector3(0, -0.25, 0))
		Toon.part(hip, Toon.sphere(0.12), Color("4a4438"), Vector3(0, -0.5, -0.05), Vector3.ZERO, Vector3(1, 0.5, 1.4))
		_legs.append(hip)
	_shell = Node3D.new()
	_shell.position.y = 0.45
	model.add_child(_shell)
	Toon.part(_shell, Toon.cone(0.6, 0.6, 0.06), Color("241f1a"), Vector3(0, 0.03, 0))
	_metal.append(Toon.part(_shell, Toon.cone(0.72, 0.62, 0.22), BRONZE, Vector3(0, 0.13, 0)))
	_metal.append(Toon.part(_shell, Toon.cone(0.6, 0.42, 0.75), BRONZE, Vector3(0, 0.58, 0)))
	_metal.append(Toon.part(_shell, Toon.sphere(0.42), BRONZE, Vector3(0, 0.94, 0), Vector3.ZERO, Vector3(1, 0.7, 1)))
	_metal.append(Toon.part(_shell, Toon.cone(0.1, 0.14, 0.2), BRONZE, Vector3(0, 1.3, 0)))
	Toon.part(_shell, Toon.cone(0.625, 0.6, 0.07), Color("d79a4e"), Vector3(0, 0.29, 0))
	# Two lamps look out through a slot in the front.
	Toon.part(_shell, Toon.capsule(0.1, 0.62), Color("1d1a16"), Vector3(0, 0.6, -0.46), Vector3(-8, 0, 90), Vector3(1, 1, 0.5))
	for side: float in [-1.0, 1.0]:
		Toon.part(_shell, Toon.sphere(0.065), Color("ffe08a"), Vector3(0.14 * side, 0.6, -0.52))


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-12.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.0)
	_stride += delta * 9.0 * pace
	_legs[0].rotation.x = sin(_stride) * 0.6 * pace
	_legs[1].rotation.x = -sin(_stride) * 0.6 * pace
	_shake = maxf(_shake - delta * 2.5, 0.0) if state != State.RING_WARN else _shake
	var lean := 0.0
	var drop := 0.45
	match state:
		State.BASH_WARN: lean = 0.3
		State.BASH: lean = -0.4
		State.OPEN:
			lean = -0.5
			drop = 0.12
		State.DEAD: drop = -1.2
	_shell.rotation.x = lerpf(_shell.rotation.x, lean, 1.0 - exp(-16.0 * delta))
	_shell.rotation.z = sin(Time.get_ticks_msec() * 0.045) * 0.13 * _shake + sin(_stride) * 0.07 * pace
	_shell.position.y = lerpf(_shell.position.y, drop, 1.0 - exp(-10.0 * delta))
