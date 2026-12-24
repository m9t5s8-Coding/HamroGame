class_name Ondru
extends Enemy
## The Drowned Bellringer. First version: Toll, Clapper Sweep and the "ring back" Read.
## Undertow, rising water and the falling bell from the design come later.

signal released

enum State { WAIT, INTRO, WALK, TOLL, SWEEP, RECOVER, RUNG, OPEN, REST }

const STONE := Color("587580")
const DARK_STONE := Color("3f5661")
const BRONZE := Color("b98645")
const MOSS := Color("5f8f4e")
const PHASES: Array[float] = [0.6, 0.25]

@export var walk_speed := 1.9

@export_group("Toll")
@export var toll_warning := 1.15
@export var toll_gap := 0.68
@export var toll_multiplier := 2.1
@export var toll_reach := 16.0
## A bell struck this long before a toll, or this long after, counts as an answer.
@export var read_early := 0.5
@export var read_late := 0.15
@export var read_composure := 150.0

@export_group("Sweep")
@export var sweep_range := 5.6
@export var sweep_half_angle := 1.75
@export var sweep_warning := 0.95
@export var sweep_multiplier := 2.9

var state := State.WAIT
var state_time := 0.0
var phase := 1

var _tolls_struck := 0
var _think_wait := 1.0
var _recover_time := 1.0
var _swept_last := false
var _swept := false
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _lamp: StandardMaterial3D
var _light: OmniLight3D
var _stride := 0.0
var _rock := 0.0


func _ready() -> void:
	super()
	# He waits facing the entrance.
	facing = PI
	is_heavy = true
	is_boss = true
	camera_distance = 8.0
	bar_height = 5.2
	composure.growth_per_opening = 0.15
	composure.regen_per_second = 12.0
	hurtbox.invulnerable = true
	_build_model()
	for bell: WallBell in get_tree().get_nodes_in_group(&"bells"):
		bell.rung.connect(_on_bell_rung)


func begin() -> void:
	Sfx.play(&"toll", global_position, 0.0)
	_set_state(State.INTRO)


## True while striking a bell would answer the current toll.
func is_readable() -> bool:
	if state != State.TOLL:
		return false
	if _tolls_struck < phase and _strike_time(_tolls_struck) - state_time <= read_early:
		return true
	return _tolls_struck > 0 and state_time - _strike_time(_tolls_struck - 1) <= read_late


func _strike_time(index: int) -> float:
	return toll_warning + toll_gap * index


func _think(delta: float) -> void:
	state_time += delta
	var offset := _to_target()
	var distance := offset.length()
	var readable := is_readable()
	for bell: WallBell in get_tree().get_nodes_in_group(&"bells"):
		bell.is_calling = readable and bell.is_ready()

	match state:
		State.INTRO:
			_turn(offset, 1.5, delta)
			if state_time > 2.2:
				hurtbox.invulnerable = false
				_set_state(State.WALK)
		State.WALK:
			if not _target_alive():
				return
			_turn(offset, 1.7, delta)
			if distance > 3.0:
				var step := _forward() * walk_speed * _speed_scale()
				velocity.x = step.x
				velocity.z = step.z
			_think_wait -= delta
			if _think_wait > 0.0:
				return
			if distance < sweep_range - 0.4 and not _swept_last:
				_begin_sweep()
			else:
				_begin_toll()
		State.TOLL:
			if _tolls_struck < phase and state_time >= _strike_time(_tolls_struck):
				_tolls_struck += 1
				_toll()
			elif _tolls_struck >= phase and state_time > _strike_time(phase - 1) + 0.5:
				_recover(1.1)
		State.SWEEP:
			if state_time < sweep_warning - 0.35:
				_turn(offset, 2.2, delta)
			_disc.move_to(global_position)
			_disc.rotation.y = facing
			_disc.set_progress(state_time / sweep_warning)
			if state_time >= sweep_warning:
				_sweep(offset)
		State.RECOVER:
			if state_time >= _recover_time:
				_think_wait = 1.1 - 0.2 * phase
				_set_state(State.WALK)
		State.RUNG:
			if state_time >= 1.7:
				_think_wait = 0.4
				_set_state(State.WALK)


func _begin_toll() -> void:
	_swept_last = false
	_tolls_struck = 0
	Sfx.play(&"tell_heavy", global_position, 3.0, 0.7)
	_set_state(State.TOLL)


func _toll() -> void:
	var hit := _make_hit(toll_multiplier, Vector3.ZERO, true)
	hit.unblockable = true
	Shockwave.spawn(get_parent(), global_position, hit, toll_reach)
	Sfx.play(&"toll", global_position, 6.0, 1.0 + 0.06 * _tolls_struck)
	GameFeel.shake(0.4)


func _begin_sweep() -> void:
	_swept_last = true
	_swept = false
	_warn(global_position, sweep_range, sweep_half_angle)
	Sfx.play(&"clang", global_position, 2.0, 0.4)
	_set_state(State.SWEEP)


func _sweep(offset: Vector3) -> void:
	_swept = true
	Sfx.play(&"swing", global_position, 6.0, 0.4)
	GameFeel.shake(0.4)
	if offset.length() < sweep_range and _forward().angle_to(offset) < sweep_half_angle:
		_target.hurtbox.receive(_make_hit(sweep_multiplier, offset.normalized() * 12.0, true))
	_recover(1.2)


func _on_bell_rung(_bell: WallBell) -> void:
	if not is_readable():
		if state == State.TOLL:
			EventBus.notice.emit("Too early")
		return
	for wave: Shockwave in get_tree().get_nodes_in_group(&"shockwaves"):
		wave.cancel()
	EventBus.notice.emit("Rung back!")
	GameFeel.hit_stop(0.14)
	GameFeel.shake(0.7)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 4.0, Color("ffd98a"), 40, 9.0, 0.14)
	_set_state(State.RUNG)
	composure.damage(read_composure)


func _recover(seconds: float) -> void:
	_recover_time = seconds
	_set_state(State.RECOVER)


func _set_state(next: State) -> void:
	if state == State.SWEEP:
		_clear_warning()
	state = next
	state_time = 0.0


func _react(_hit: HitInfo) -> void:
	_rock = 0.6
	if phase <= PHASES.size() and health.ratio() <= PHASES[phase - 1]:
		phase += 1
		EventBus.notice.emit("Two tolls now" if phase == 2 else "Three tolls now")


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 4.0, 0.7)
	GameFeel.hit_stop(0.16)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_think_wait = 0.3
		_set_state(State.WALK)


## Keepers are released, not slain: he sets the bell down and stays.
func _fall() -> void:
	_set_state(State.REST)
	for bell: WallBell in get_tree().get_nodes_in_group(&"bells"):
		bell.is_calling = false
	for wave: Shockwave in get_tree().get_nodes_in_group(&"shockwaves"):
		wave.cancel()
	GameFeel.hit_stop(0.2)
	Sfx.play(&"toll", global_position, 4.0, 1.5)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 4.0, Color("ffe9a8"), 60, 7.0, 0.12)
	released.emit()


# --- Look -------------------------------------------------------------------

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _build_model() -> void:
	_hips = _joint(model, Vector3(0, 1.35, 0))
	for side: float in [-1.0, 1.0]:
		var leg := _joint(_hips, Vector3(0.55 * side, 0.1, 0))
		Toon.part(leg, Toon.cone(0.46, 0.34, 1.4), DARK_STONE, Vector3(0, -0.72, 0))
		_legs.append(leg)
	_torso = _joint(_hips, Vector3.ZERO)
	Toon.part(_torso, Toon.cone(0.85, 1.25, 1.7), STONE, Vector3(0, 0.85, 0))
	Toon.part(_torso, Toon.sphere(1.25), STONE, Vector3(0, 1.7, 0.05), Vector3.ZERO, Vector3(1.05, 0.55, 0.9))
	Toon.part(_torso, Toon.cone(0.95, 0.98, 0.28), BRONZE, Vector3(0, 0.25, 0))
	for i in 7:
		var angle := (i - 3) * 0.27
		Toon.part(_torso, Toon.cone(0.0, 0.2, 1.1 - absf(i - 3) * 0.14), MOSS, Vector3(sin(angle) * 1.0, 1.5, -cos(angle) * 1.02), Vector3(6, -rad_to_deg(angle), 0))
	for side: float in [-1.0, 1.0]:
		var arm := _joint(_torso, Vector3(1.4 * side, 1.75, 0))
		Toon.part(arm, Toon.sphere(0.5), STONE)
		Toon.part(arm, Toon.cone(0.38, 0.3, 1.9), DARK_STONE, Vector3(0, -0.95, 0))
		Toon.part(arm, Toon.cone(0.42, 0.42, 0.24), BRONZE, Vector3(0, -1.7, 0))
		Toon.part(arm, Toon.sphere(0.46), STONE, Vector3(0, -2.05, 0))
		_arms.append(arm)
	# The clapper he sweeps with, dragged on a chain.
	for i in 5:
		Toon.part(_arms[1], Toon.sphere(0.13), BRONZE, Vector3(0, -2.35, -0.25 - 0.3 * i))
	Toon.part(_arms[1], Toon.sphere(0.5), BRONZE, Vector3(0, -2.35, -2.0))

	_head = _joint(_torso, Vector3(0, 2.3, 0))
	Toon.part(_head, Toon.cone(1.0, 0.85, 0.3), BRONZE, Vector3(0, 0.1, 0))
	Toon.part(_head, Toon.cone(0.82, 0.55, 1.0), BRONZE, Vector3(0, 0.72, 0))
	Toon.part(_head, Toon.sphere(0.55), BRONZE, Vector3(0, 1.2, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	Toon.part(_head, Toon.cone(0.14, 0.2, 0.3), DARK_STONE, Vector3(0, 1.6, 0))
	_lamp = StandardMaterial3D.new()
	_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Light shows through the crack in the bell and through two round eyes.
	for shape: Array in [[Vector3(0.33, 0.62, -0.69), Vector3(0.1, 0.13, 0.05)], [Vector3(-0.33, 0.62, -0.69), Vector3(0.1, 0.13, 0.05)],
			[Vector3(0.06, 0.95, -0.62), Vector3(0.035, 0.3, 0.05)], [Vector3(0.0, 0.3, -0.83), Vector3(0.035, 0.22, 0.05)]]:
		var gleam := Toon.part(_head, Toon.sphere(1.0), Color.WHITE, shape[0], Vector3(-12, 0, 8), shape[1])
		gleam.material_override = _lamp
	_light = OmniLight3D.new()
	_light.light_color = Color("ffd98a")
	_light.omni_range = 9.0
	_light.position = Vector3(0, 0.6, -1.3)
	_head.add_child(_light)


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-8.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.0)
	_stride += delta * 4.2 * pace
	_rock = maxf(_rock - delta * 3.0, 0.0)
	var step := sin(_stride) * pace
	var height := 1.35 + absf(cos(_stride)) * 0.08 * pace
	var lean := 0.0
	var twist := 0.0
	var head := 0.1 * sin(Time.get_ticks_msec() * 0.0012)
	var arms := Vector2(-step * 0.35, step * 0.35)
	var spread := 0.12
	var glow := 0.8
	var speed := 9.0
	match state:
		State.WAIT:
			height = 0.95
			head = -0.5
			glow = 0.15
		State.INTRO:
			# He bows before fighting.
			lean = -0.55 * sin(clampf(state_time / 2.0, 0.0, 1.0) * PI)
		State.TOLL:
			var next := _strike_time(mini(_tolls_struck, phase - 1)) - state_time
			var struck := _tolls_struck > 0 and state_time - _strike_time(_tolls_struck - 1) < 0.22
			head = -0.65 if struck else 0.55
			lean = -0.2 if struck else 0.15
			spread = 0.75
			glow = 3.0 if struck else 1.0 + 1.6 * clampf(1.0 - next / toll_warning, 0.0, 1.0)
			speed = 26.0 if struck else 7.0
		State.SWEEP:
			twist = -1.0
			arms = Vector2(0.2, 0.9)
			spread = 0.6
		State.RECOVER:
			if _swept_last and state_time < 0.5:
				twist = 1.3
				arms = Vector2(0.2, 1.1)
				spread = 0.6
				speed = 20.0
		State.RUNG:
			lean = 0.3
			head = 0.35 * sin(state_time * 22.0)
			spread = 0.9
			glow = 1.5 + sin(state_time * 40.0)
		State.OPEN:
			height = 0.85
			lean = -0.6
			head = -0.4
			spread = 0.35
			glow = 0.4
		State.REST:
			height = 0.75
			lean = -0.3
			head = -0.25
			glow = 0.6
			speed = 2.0
	var blend := 1.0 - exp(-speed * delta)
	_hips.position.y = lerpf(_hips.position.y, height, blend)
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, blend)
	_torso.rotation.y = lerpf(_torso.rotation.y, twist, blend)
	_head.rotation.x = lerpf(_head.rotation.x, head, blend)
	_head.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.12 * _rock
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arms[i], blend)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, spread * side, blend)
		_legs[i].rotation.x = step * 0.5 * -side
	_lamp.albedo_color = Color(1.0, 0.85, 0.52) * lerpf(0.35, 1.0, clampf(glow, 0.0, 1.0))
	_light.light_energy = lerpf(_light.light_energy, glow, blend)
