class_name Sylvane
extends Enemy
## Who kept the song. Her singers cue every attack; silence them in the order they sang and
## she loses her place. In a Fermata she strikes the loudest thing she hears. Below a quarter
## she leaves the podium and sings alone, faster and unprotected.

signal released
signal phase_changed(phase: int)
signal lost_place

enum State { WAIT, INTRO, REST_BEAT, CUE, CONDUCT, FERMATA, SWEEP, STUMBLE, OPEN, RELEASED }
enum Voice { LOW, MIDDLE, HIGH }

const PHASES: Array[float] = [0.62, 0.27]
const ROBE := Color("3b2f63")
const BARK := Color("8a7260")
const PALE := Color("e9e2d2")

@export var cue_gap := 0.75
## Time after the last voice in which they can still be answered.
@export var answer_time := 1.9
@export var read_composure := 130.0
@export var fermata_time := 2.8
## Anything carrying further than this gives you away. Walking does not.
@export var fermata_limit := 5.0
@export var walk_speed := 2.5
@export var sweep_range := 4.6
@export var sweep_half_angle := 1.2
@export var sweep_warning := 0.8

var state := State.WAIT
var state_time := 0.0
var phase := 1
var singers: Array[RootSinger] = []
## The voices of the coming attacks, in order.
var cue: Array[int] = []

var _answered := 0
var _called := 0
var _spoiled := false
var _wait := 1.0
var _round := 0
var _last := -1
## Things to do later in the current attack: [seconds left, Callable].
var _jobs: Array[Array] = []
var _conduct_time := 0.0
var _loudest := 0.0
var _loud_at := Vector3.ZERO
var _torso: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _podium: Node3D
var _light: OmniLight3D


func _ready() -> void:
	super()
	add_to_group(&"listeners")
	facing = PI
	is_heavy = true
	is_boss = true
	phase_marks = PHASES
	camera_distance = 8.0
	bar_height = 4.6
	burn_scale = 0.6
	composure.growth_per_opening = 0.15
	composure.regen_per_second = 10.0
	hurtbox.invulnerable = true
	_build_model()


func set_singers(list: Array[RootSinger]) -> void:
	singers = list
	for singer in singers:
		singer.struck.connect(_on_struck)


func begin() -> void:
	Sfx.play(&"tell", global_position, 2.0, 1.8)
	_set_state(State.INTRO)


func hear(at: Vector3, reach: float) -> void:
	if state == State.FERMATA and state_time > 0.45 and reach > _loudest:
		_loudest = reach
		_loud_at = at


func _think(delta: float) -> void:
	state_time += delta
	_run_jobs(delta)
	var offset := _to_target()
	match state:
		State.INTRO:
			if state_time > 2.0:
				hurtbox.invulnerable = false
				_wait = 0.8
				_set_state(State.REST_BEAT)
		State.REST_BEAT:
			_turn(offset, 2.5, delta)
			if not _target_alive():
				return
			if phase == 3:
				_approach(offset)
			if state_time >= _wait:
				_next_move(offset.length())
		State.CUE:
			_turn(offset, 2.0, delta)
			while _called < cue.size() and state_time >= _called * cue_gap:
				_call_voice(cue[_called])
				_called += 1
			if state_time >= (cue.size() - 1) * cue_gap + _answer_time():
				_conduct()
		State.CONDUCT:
			_turn(offset, 2.0, delta)
			if _jobs.is_empty() and state_time > _conduct_time:
				_beat(1.5 if phase < 3 else 0.9)
		State.FERMATA:
			if state_time >= fermata_time:
				_end_fermata()
		State.SWEEP:
			if state_time < sweep_warning - 0.3:
				_turn(offset, 3.0, delta)
			_disc.move_to(global_position)
			_disc.rotation.y = facing
			_disc.set_progress(state_time / sweep_warning)
			if state_time >= sweep_warning:
				Sfx.play(&"swing", global_position, 5.0, 0.6)
				if offset.length() < sweep_range and _forward().angle_to(offset) < sweep_half_angle:
					_target.hurtbox.receive(_make_hit(2.3, offset.normalized() * 10.0, true))
				_beat(0.9)
		State.STUMBLE:
			if state_time > 2.0:
				_beat(0.5)


func _answer_time() -> float:
	return answer_time if phase < 3 else 0.35


func _approach(offset: Vector3) -> void:
	if offset.length() > 3.2:
		var step := _forward() * walk_speed * _speed_scale()
		velocity.x = step.x
		velocity.z = step.z


func _next_move(distance: float) -> void:
	_round += 1
	if _round % 4 == 0:
		_begin_fermata()
		return
	if phase == 3 and distance < sweep_range and _round % 2 == 0:
		_set_state(State.SWEEP)
		_warn(global_position, sweep_range, sweep_half_angle)
		Sfx.play(&"tell_heavy", global_position, 2.0, 1.2)
		return
	# Never the same first voice twice running.
	var order: Array[int] = [0, 1, 2]
	order.shuffle()
	if order[0] == _last:
		order.append(order.pop_front())
	_last = order[0]
	begin_cue(order.slice(0, 1 if phase == 1 else 2))


func begin_cue(voices: Array[int]) -> void:
	cue = voices
	_called = 0
	_answered = 0
	_spoiled = false
	_set_state(State.CUE)


func _call_voice(voice: int) -> void:
	if phase == 3:
		# She has nobody left to sing it for her.
		Sfx.play(RootVoice.SOUNDS[voice], global_position, 6.0, 1.15)
	else:
		singers[voice].call_out()


func _on_struck(part: int) -> void:
	if state != State.CUE or _spoiled:
		return
	if cue[_answered] != part:
		_spoiled = true
		EventBus.notice.emit("Out of order")
		_hush_singers()
		return
	_answered += 1
	if _answered < cue.size():
		return
	EventBus.notice.emit("She loses her place!")
	lost_place.emit()
	GameFeel.hit_stop(0.14)
	_stumble(read_composure)


func _stumble(strain: float) -> void:
	_hush_singers()
	_set_state(State.STUMBLE)
	composure.damage(strain)


func _hush_singers() -> void:
	for singer in singers:
		singer.calling = false


func _beat(seconds: float) -> void:
	_wait = seconds
	_set_state(State.REST_BEAT)


# --- Attacks ----------------------------------------------------------------

func _conduct() -> void:
	_hush_singers()
	_set_state(State.CONDUCT)
	_conduct_time = 0.6
	var start := 0.0
	for voice in cue:
		match voice:
			Voice.LOW: start = _low(start)
			Voice.MIDDLE: start = _middle(start)
			Voice.HIGH: start = _high(start)


func _later(seconds: float, action: Callable) -> void:
	_jobs.append([seconds, action])


func _run_jobs(delta: float) -> void:
	for job in _jobs.duplicate():
		job[0] -= delta
		if job[0] <= 0.0:
			_jobs.erase(job)
			job[1].call()


## Roots come up wherever you were. Keep moving.
func _low(start: float) -> float:
	var count := 4 + phase
	for i in count:
		_later(start + i * 0.42, func() -> void:
			Sfx.play(&"tell", _target.global_position, -6.0, 0.6)
			Eruption.spawn(get_parent(), _floor(_target.global_position), 2.0, 0.85, _make_hit(1.6, Vector3.ZERO, true)))
	return start + count * 0.42 * 0.6 + 0.4


## Thorns along lines. Stand in the gaps.
func _middle(start: float) -> float:
	var yaw := randf() * PI
	for i in 1 if phase == 1 else 2:
		_later(start + i * 1.25, func() -> void:
			Sfx.play(&"tell_heavy", global_position, 2.0, 1.1)
			ThornLattice.spawn(get_parent(), _floor(_target.global_position) + Vector3(ThornLattice.SPACING * 0.0, 0, 0), yaw + i * PI * 0.5, 1.35, _make_hit(1.9, Vector3.ZERO, true)))
	return start + 1.0


## Moths. Gale turns them away, Ember burns them, and a parry sends one back.
func _high(start: float) -> float:
	for volley in 1 + phase:
		_later(start + volley * 0.7, func() -> void:
			var from := global_position + Vector3.UP * 1.4
			var towards := _to_target().normalized()
			for i in 5:
				var direction := towards.rotated(Vector3.UP, (i - 2) * 0.24)
				var moth := Projectile.fire(get_parent(), from + direction * 1.2, direction * 8.5, _make_hit(0.8))
				moth.dress_as_moth()
			Sfx.play(&"wind", global_position, 2.0, 1.8))
	return start + 0.8


func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, 0.03, at.z)


func _begin_fermata() -> void:
	_loudest = 0.0
	Music.set_ducked(true)
	EventBus.notice.emit("Fermata. Make no sound")
	Sfx.play(&"tell", global_position, 0.0, 0.5)
	_set_state(State.FERMATA)


func _end_fermata() -> void:
	Music.set_ducked(false)
	if _loudest < fermata_limit:
		EventBus.notice.emit("She hears nothing, and falters")
		_stumble(70.0)
		return
	_face(_loud_at - global_position)
	Eruption.spawn(get_parent(), _floor(_loud_at), 4.0, 0.55, _make_hit(3.0, Vector3.ZERO, true))
	Sfx.play(&"voice_high", global_position, 8.0, 1.3)
	var fooled := _loud_at.distance_to(_target.global_position) > 5.0
	if fooled:
		EventBus.notice.emit("She struck the wrong thing")
	_beat(2.6 if fooled else 1.3)


# --- Reactions --------------------------------------------------------------

func _guard_factor(_hit: HitInfo) -> float:
	return 1.25 if phase == 3 else 1.0


func _react(_hit: HitInfo) -> void:
	if phase > PHASES.size() or health.ratio() > PHASES[phase - 1]:
		return
	phase += 1
	phase_changed.emit(phase)
	if phase == 2:
		EventBus.notice.emit("Two voices now")
		return
	EventBus.notice.emit("She steps down, and sings alone")
	_hush_singers()
	Music.set_ducked(false)
	_podium.visible = false
	if state != State.OPEN:
		_beat(1.6)


func _set_state(next: State) -> void:
	if state == State.SWEEP:
		_clear_warning()
	if next in [State.STUMBLE, State.OPEN, State.RELEASED]:
		_jobs.clear()
	if state == State.FERMATA:
		Music.set_ducked(false)
	state = next
	state_time = 0.0


func _on_opened() -> void:
	Sfx.play(&"bell", global_position, 4.0, 0.8)
	GameFeel.hit_stop(0.16)
	EventBus.enemy_opened.emit(self)
	_hush_singers()
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_beat(0.6)


## Released, not slain. She lowers the baton and lets the last bar go.
func _fall() -> void:
	_set_state(State.RELEASED)
	_hush_singers()
	for effect in get_tree().get_nodes_in_group(&"boss_effects") + get_tree().get_nodes_in_group(&"projectiles"):
		effect.queue_free()
	GameFeel.hit_stop(0.2)
	Sfx.play(&"voice_mid", global_position, 6.0, 0.8)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 3.0, Color("ffe9a8"), 60, 7.0, 0.12)
	released.emit()


# --- Look -------------------------------------------------------------------

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _build_model() -> void:
	# The podium she has grown into.
	_podium = _joint(model, Vector3.ZERO)
	Toon.part(_podium, Toon.cone(1.5, 1.0, 0.9), BARK.darkened(0.2), Vector3(0, 0.45, 0))
	for i in 8:
		var angle := TAU * i / 8.0
		Toon.part(_podium, Toon.cone(0.3, 0.03, 2.2), BARK, Vector3(cos(angle) * 1.2, 0.35, sin(angle) * 1.2), Vector3(sin(angle) * 72.0, 0, -cos(angle) * 72.0))
	Toon.part(model, Toon.cone(0.95, 0.42, 2.3), ROBE, Vector3(0, 1.15, 0))
	Toon.part(model, Toon.cone(1.0, 0.95, 0.14), Color("c8d96f"), Vector3(0, 0.1, 0))
	_torso = _joint(model, Vector3(0, 2.2, 0))
	Toon.part(_torso, Toon.cone(0.42, 0.52, 1.0), ROBE, Vector3(0, 0.4, 0))
	Toon.part(_torso, Toon.cone(0.6, 0.3, 0.35), PALE, Vector3(0, 0.95, 0))
	for side: float in [-1.0, 1.0]:
		var arm := _joint(_torso, Vector3(0.52 * side, 0.85, 0))
		Toon.part(arm, Toon.capsule(0.11, 1.3), BARK, Vector3(0, -0.6, 0))
		# Sleeves like moth wings.
		Toon.part(arm, Toon.sphere(0.75), Color("c9b4e0"), Vector3(0.16 * side, -0.75, 0.12), Vector3(0, 0, 10 * side), Vector3(0.34, 1.0, 0.14))
		Toon.part(arm, Toon.sphere(0.2), Color("f08a4b"), Vector3(0.2 * side, -0.95, 0.0), Vector3.ZERO, Vector3(0.6, 1, 0.8))
		_arms.append(arm)
	Toon.part(_arms[1], Toon.cone(0.02, 0.05, 1.3), PALE, Vector3(0, -1.35, -0.5), Vector3(-68, 0, 0))
	_head = _joint(_torso, Vector3(0, 1.2, 0))
	Toon.part(_head, Toon.sphere(0.36), PALE, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(0.88, 1.15, 0.92))
	Toon.part(_head, Toon.sphere(0.4), Color("6f8a5a"), Vector3(0, 0.38, 0.1), Vector3.ZERO, Vector3(0.95, 1, 0.95))
	for side: float in [-1.0, 1.0]:
		Toon.part(_head, Props.box_mesh(Vector3(0.13, 0.03, 0.05)), Color("20263a"), Vector3(0.13 * side, 0.27, -0.32), Vector3(0, 0, -10 * side))
		for k in 3:
			Toon.part(_head, Toon.cone(0.07 - k * 0.015, 0.01, 1.3 - k * 0.25), BARK, Vector3((0.3 + k * 0.24) * side, 0.95 + k * 0.12, 0.05), Vector3(-10 + k * 14, 0, (-24 - k * 24) * side))
	_light = OmniLight3D.new()
	_light.light_color = Color("e8d9a0")
	_light.omni_range = 9.0
	_light.position = Vector3(0, 1.0, -1.4)
	_torso.add_child(_light)


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-8.0 * delta))
	var t := Time.get_ticks_msec() * 0.001
	var arms := Vector2(0.25, 0.25)
	var spread := 0.3
	var lean := 0.0
	var head := 0.0
	var glow := 0.9
	var speed := 9.0
	match state:
		State.WAIT:
			head = -0.45
			glow = 0.3
		State.INTRO:
			# Three taps on the stand: take your place.
			arms = Vector2(0.4, 1.1 + 0.3 * absf(sin(state_time * 5.0)))
		State.CUE:
			arms = Vector2(1.2 + 0.5 * sin(t * 5.0), 1.6 - 0.5 * sin(t * 5.0))
			spread = 0.6
			glow = 1.8
		State.CONDUCT:
			arms = Vector2(2.4 + 0.5 * sin(t * 8.0), 2.4 - 0.5 * sin(t * 8.0))
			spread = 0.9
			glow = 2.4
			speed = 16.0
		State.FERMATA:
			# The baton stays up. Nothing moves.
			arms = Vector2(0.5, 3.0)
			head = 0.25
			glow = 0.15
		State.SWEEP:
			arms = Vector2(0.6, 1.5)
			spread = 1.4
			glow = 2.0
		State.STUMBLE:
			lean = 0.2 * sin(state_time * 9.0)
			arms = Vector2(-0.3, 0.6)
			head = 0.3 * sin(state_time * 7.0)
		State.OPEN:
			lean = -0.7
			head = -0.5
			glow = 0.4
		State.RELEASED:
			arms = Vector2(0.1, 0.1)
			spread = 0.1
			head = -0.3
			speed = 2.0
	var blend := 1.0 - exp(-speed * delta)
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arms[i], blend)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, spread * (-1.0 if i == 0 else 1.0), blend)
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, blend)
	_head.rotation.x = lerpf(_head.rotation.x, head, blend)
	_light.light_energy = lerpf(_light.light_energy, glow, blend)
