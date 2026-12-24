class_name HummingStone
extends Node3D
## Listens for its own tune. It plays a few notes; strike its three chimes in that order.

const PITCHES: Array[float] = [0.8, 1.0, 1.25]
const NOTE_TIME := 0.55

var id := ""
var tune: Array = [0, 2, 1]

var _heard := 0
var _chimes: Array[Node3D] = []
var _glow: Array[StandardMaterial3D] = []
var _bright: Array[float] = [0.0, 0.0, 0.0]
var _playing := false
var _use: Interactable
var _face: StandardMaterial3D


func _ready() -> void:
	var stone := Color("8c93a0")
	Toon.part(self, Toon.capsule(0.75, 3.0), stone, Vector3(0, 1.1, 0), Vector3(4, 0, 3))
	_face = StandardMaterial3D.new()
	_face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Toon.part(self, Toon.sphere(0.3), Color.WHITE, Vector3(0, 1.7, 0.66), Vector3.ZERO, Vector3(1, 1, 0.3)).material_override = _face
	for i in 3:
		_add_chime(i)
	_use = Interactable.new()
	_use.prompt = "Listen to the stone"
	_use.interacted.connect(func(_player: Player) -> void: play_tune())
	add_child(_use)
	_refresh()


func is_awake() -> bool:
	return GameState.has_flag(StringName("stone:" + id))


func play_tune() -> void:
	if _playing:
		return
	_playing = true
	_heard = 0
	for note: int in tune:
		_sound(note)
		await get_tree().create_timer(NOTE_TIME, false).timeout
		if not is_inside_tree():
			return
	_playing = false
	if not is_awake():
		EventBus.notice.emit("Strike the chimes in the same order")


func strike(chime: int) -> void:
	if _playing:
		return
	_sound(chime)
	if is_awake():
		return
	if tune[_heard] != chime:
		_heard = 1 if tune[0] == chime else 0
		Sfx.play(&"clang", global_position, -8.0, 0.6)
		return
	_heard += 1
	if _heard == tune.size():
		GameState.set_flag(StringName("stone:" + id))
		EventBus.happened.emit("stone")
		EventBus.notice.emit("The stone hums with you   +stamina")
		Burst.spawn(get_parent(), global_position + Vector3.UP * 2.0, Color("ffe9a8"), 40, 6.0, 0.1)
		Sfx.play(&"bell", global_position, 4.0, 1.5)
		_refresh()


func _refresh() -> void:
	_face.albedo_color = Color("ffe9a8") if is_awake() else Color("4e6f8f")


func _sound(note: int) -> void:
	_bright[note] = 1.0
	Sfx.play(&"bell", _chimes[note].global_position, 2.0, PITCHES[note])


func _process(delta: float) -> void:
	for i in 3:
		_bright[i] = maxf(_bright[i] - delta * 1.8, 0.0)
		_glow[i].albedo_color = Color("5a8fb0").lerp(Color("fff3c4"), _bright[i])
		_chimes[i].scale = Vector3.ONE * (1.0 + 0.18 * _bright[i])


func _add_chime(i: int) -> void:
	var angle := TAU * i / 3.0 + PI / 6.0
	var chime := Node3D.new()
	chime.position = Vector3(cos(angle), 0.0, sin(angle)) * 2.6
	add_child(chime)
	_chimes.append(chime)
	# The highest note is the shortest chime.
	var tall := 1.9 - i * 0.45
	Toon.part(chime, Toon.cone(0.16, 0.11, tall), Props.BRONZE, Vector3(0, tall * 0.5, 0))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Toon.part(chime, Toon.sphere(0.24), Color.WHITE, Vector3(0, tall + 0.1, 0)).material_override = glow
	_glow.append(glow)
	var box := Hurtbox.new()
	box.team = Hurtbox.Team.ENEMY
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	shape.shape = sphere
	box.add_child(shape)
	box.position.y = 0.9
	chime.add_child(box)
	box.hit_received.connect(func(_hit: HitInfo) -> void: strike(i))
