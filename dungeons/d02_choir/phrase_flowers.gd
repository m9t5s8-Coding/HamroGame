class_name PhraseFlowers
extends Node3D
## Three flowers that sing a phrase. Give it back by striking them in the same order, and
## a root grows across the gap. Three phrases make the whole bridge.

const PHRASES: Array[Array] = [[0, 1, 2], [2, 0, 1, 1], [1, 2, 0, 2, 1]]
const PITCHES: Array[float] = [0.75, 1.0, 1.34]
const NOTE_TIME := 0.6

## Local start and end of the bridge.
var bridge_from := Vector3.ZERO
var bridge_to := Vector3.ZERO

var grown := 0
var _heard := 0
var _playing := false
var _flowers: Array[Node3D] = []
var _bright: Array[float] = [0.0, 0.0, 0.0]
var _pieces: Array[StaticBody3D] = []


func _ready() -> void:
	for i in 3:
		_add_flower(i)
	for i in 3:
		var a := bridge_from.lerp(bridge_to, i / 3.0)
		var b := bridge_from.lerp(bridge_to, (i + 1) / 3.0)
		var piece := DungeonKit.block(self, Vector3(a.x, a.y - 0.8, a.z - 1.6), Vector3(b.x, a.y, b.z + 1.6), RootWay.BARK, 0.0)
		_pieces.append(piece)
	grown = GameState.count_flags("d02:phrase_")
	var use := Interactable.new()
	use.prompt = "Listen to the flowers"
	use.interacted.connect(func(_who: Player) -> void: sing())
	add_child(use)
	_show_pieces(true)


func sing() -> void:
	if _playing or grown >= PHRASES.size():
		return
	_playing = true
	_heard = 0
	for note: int in PHRASES[grown]:
		_sound(note)
		await get_tree().create_timer(NOTE_TIME, false).timeout
		if not is_inside_tree():
			return
	_playing = false


func strike(flower: int) -> void:
	if _playing:
		return
	_sound(flower)
	if grown >= PHRASES.size():
		return
	var phrase := PHRASES[grown]
	if phrase[_heard] != flower:
		_heard = 1 if phrase[0] == flower else 0
		Sfx.play(&"crack", global_position, -6.0)
		return
	_heard += 1
	if _heard < phrase.size():
		return
	_heard = 0
	GameState.set_flag(StringName("d02:phrase_%d" % grown))
	grown += 1
	Sfx.play(&"crack", global_position, 4.0, 0.6)
	EventBus.notice.emit("The root grows" if grown < 3 else "The root reaches the other side")
	_show_pieces(false)


func _show_pieces(at_once: bool) -> void:
	for i in _pieces.size():
		var up := i < grown
		(_pieces[i].get_child(1) as CollisionShape3D).set_deferred(&"disabled", not up)
		if at_once or not up:
			_pieces[i].scale = Vector3.ONE
			_pieces[i].visible = up
		elif not _pieces[i].visible:
			_pieces[i].visible = true
			Burst.spawn(get_parent(), _pieces[i].global_position, Color("9cd07a"), 30, 6.0, 0.12)


func _sound(note: int) -> void:
	_bright[note] = 1.0
	Sfx.play(&"voice_mid", _flowers[note].global_position, 2.0, PITCHES[note])
	Hearing.noise(self, _flowers[note].global_position, Hearing.SPELL, false)


func _process(delta: float) -> void:
	for i in 3:
		_bright[i] = maxf(_bright[i] - delta * 1.8, 0.0)
		_flowers[i].scale = Vector3.ONE * (1.0 + 0.3 * _bright[i])


func _add_flower(i: int) -> void:
	var flower := Node3D.new()
	flower.position = Vector3(0, 0, (i - 1) * 3.2)
	add_child(flower)
	_flowers.append(flower)
	# The lowest note is the tallest flower.
	var tall := 1.9 - i * 0.4
	Toon.part(flower, Toon.cone(0.09, 0.06, tall), Color("5fa35a"), Vector3(0, tall * 0.5, 0))
	for k in 6:
		var angle := TAU * k / 6.0
		Toon.part(flower, Toon.sphere(0.24), [Color("4f8fa0"), Color("c8d96f"), Color("a78be0")][i], Vector3(cos(angle) * 0.3, tall + 0.1, sin(angle) * 0.3), Vector3.ZERO, Vector3(1, 0.6, 1))
	Toon.part(flower, Toon.sphere(0.2), Color("ffe9a8"), Vector3(0, tall + 0.18, 0))
	var box := Hurtbox.new()
	box.team = Hurtbox.Team.ENEMY
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	shape.shape = sphere
	box.add_child(shape)
	box.position.y = 1.0
	flower.add_child(box)
	box.hit_received.connect(func(_hit: HitInfo) -> void: strike(i))
