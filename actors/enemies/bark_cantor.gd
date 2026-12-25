class_name BarkCantor
extends Enemy
## The choirmaster's deputy. Its song heals everyone near it, so do not let it finish.

enum State { WALK, SING, SLAM, STAMP, RECOVER, OPEN, DEAD }

const WOOD := Color("7a5f48")
const ROBE := Color("5a3f6a")

@export var walk_speed := 2.4
@export var sing_time := 4.5
@export var sing_heal := 0.045
@export var slam_range := 4.4
@export var slam_half_angle := 0.9
@export var slam_warning := 0.9
@export var slam_multiplier := 2.5
@export var stamp_warning := 1.1

var state := State.WALK
var state_time := 0.0

var _wait := 1.2
var _moves := 0
var _note := 0.0
var _torso: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _halo: MeshInstance3D


func _ready() -> void:
	super()
	is_heavy = true
	burn_scale = 1.3
	bar_height = 3.4
	_build_model()


func _think(delta: float) -> void:
	state_time += delta
	_wait = maxf(_wait - delta, 0.0)
	var offset := _to_target()
	var distance := offset.length()
	match state:
		State.WALK:
			if not _target_alive():
				return
			_turn(offset, 2.4, delta)
			if _wait <= 0.0:
				_moves += 1
				if _moves % 3 == 0:
					Sfx.play(&"voice_low", global_position, 4.0)
					EventBus.notice.emit("It is singing. Break its Composure")
					_note = 0.0
					_set_state(State.SING)
				elif distance < slam_range - 0.4:
					_set_state(State.SLAM)
					_warn(global_position, slam_range, slam_half_angle)
					Sfx.play(&"tell_heavy", global_position, 2.0)
				elif distance > 6.0 or _moves % 2 == 0:
					_set_state(State.STAMP)
					_warn(global_position, 2.4)
					Sfx.play(&"tell_heavy", global_position, 2.0, 0.7)
				else:
					_moves -= 1
			if state == State.WALK and distance > 2.6:
				var step := _forward() * walk_speed * _speed_scale()
				velocity.x = step.x
				velocity.z = step.z
		State.SING:
			_note -= delta
			if _note <= 0.0:
				_note = 1.5
				Sfx.play(&"voice_low", global_position, 2.0, 1.2)
			for other: Enemy in get_tree().get_nodes_in_group(&"enemies"):
				other.health.heal(other.health.maximum * sing_heal * delta * (0.5 if other == self else 1.6))
			if state_time >= sing_time:
				_rest(1.0)
		State.SLAM:
			if state_time < slam_warning - 0.3:
				_turn(offset, 3.0, delta)
			_disc.move_to(global_position)
			_disc.rotation.y = facing
			_disc.set_progress(state_time / slam_warning)
			if state_time >= slam_warning:
				Sfx.play(&"hit_big", global_position, 3.0, 0.7)
				GameFeel.shake(0.4)
				if distance < slam_range and _forward().angle_to(offset) < slam_half_angle:
					_target.hurtbox.receive(_make_hit(slam_multiplier, offset.normalized() * 11.0, true))
				_rest(1.3)
		State.STAMP:
			_disc.move_to(global_position)
			_disc.set_progress(state_time / stamp_warning)
			if state_time >= stamp_warning:
				Shockwave.spawn(get_parent(), global_position, _make_hit(1.7, Vector3.ZERO, true), 13.0)
				Sfx.play(&"hit_big", global_position, 4.0, 0.5)
				GameFeel.shake(0.5)
				_rest(1.2)
		State.RECOVER:
			if state_time >= _wait:
				_wait = 0.9
				_set_state(State.WALK)


func _rest(seconds: float) -> void:
	_set_state(State.RECOVER)
	_wait = seconds


func _set_state(next: State) -> void:
	if state in [State.SLAM, State.STAMP]:
		_clear_warning()
	state = next
	state_time = 0.0


## A song is easy to upset: heavy blows during it do double Composure damage.
func _react(hit: HitInfo) -> void:
	if state == State.SING and hit.heavy:
		composure.damage(hit.composure)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 2.0, 0.8)
	GameFeel.hit_stop(0.16)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_wait = 0.4
		_set_state(State.WALK)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _build_model() -> void:
	Toon.part(model, Toon.cone(0.85, 0.5, 1.7), ROBE, Vector3(0, 0.85, 0))
	_torso = Node3D.new()
	_torso.position.y = 1.6
	model.add_child(_torso)
	Toon.part(_torso, Toon.cone(0.5, 0.62, 1.0), WOOD, Vector3(0, 0.4, 0))
	Toon.part(_torso, Toon.cone(0.75, 0.55, 0.3), Color("c8d96f"), Vector3(0, 0.85, 0))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.66 * side, 0.75, 0)
		_torso.add_child(arm)
		Toon.part(arm, Toon.cone(0.2, 0.28, 1.5), WOOD, Vector3(0, -0.7, 0))
		_arms.append(arm)
	_head = Node3D.new()
	_head.position.y = 1.15
	_torso.add_child(_head)
	Toon.part(_head, Toon.cone(0.3, 0.36, 0.6), WOOD.lightened(0.1), Vector3(0, 0.2, 0))
	Toon.part(_head, Toon.sphere(0.13), Color("2a2028"), Vector3(0, 0.1, -0.3), Vector3.ZERO, Vector3(1, 1.3, 0.5))
	for side: float in [-1.0, 1.0]:
		Toon.part(_head, Toon.sphere(0.05), Color("ffe08a"), Vector3(0.13 * side, 0.32, -0.33))
		Toon.part(_head, Toon.cone(0.09, 0.01, 0.9), WOOD, Vector3(0.3 * side, 0.75, 0), Vector3(0, 0, -28 * side))
	_halo = Toon.part(model, Toon.cone(1.0, 1.0, 0.05), Color("ffe08a"), Vector3(0, 0.05, 0))
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-9.0 * delta))
	var arms := Vector2(0.15, 0.15)
	var spread := 0.2
	var lean := 0.04 * sin(Time.get_ticks_msec() * 0.003)
	var head := 0.0
	match state:
		State.SING:
			spread = 1.3 + 0.2 * sin(state_time * 4.0)
			head = 0.5
		State.SLAM: arms = Vector2(2.8, 2.8)
		State.STAMP:
			lean = 0.3
			arms = Vector2(-0.6, -0.6)
		State.RECOVER:
			arms = Vector2(0.5, 0.5)
			lean = -0.35
		State.OPEN:
			lean = -0.8
			head = -0.5
	var blend := 1.0 - exp(-12.0 * delta)
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arms[i], blend)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, spread * (-1.0 if i == 0 else 1.0), blend)
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, blend)
	_head.rotation.x = lerpf(_head.rotation.x, head, blend)
	_halo.visible = state == State.SING
	_halo.scale = Vector3(1, 1, 1) * (1.5 + 3.0 * fposmod(state_time * 0.7, 1.0))
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
