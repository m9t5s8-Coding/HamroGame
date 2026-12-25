class_name ThornLattice
extends Node3D
## Parallel lines glow on the floor, then thorns shoot up along them. Stand in the gaps.

const WIDTH := 1.5
const SPACING := 4.2
const LENGTH := 32.0

var _hit: HitInfo
var _delay := 1.4
var _age := 0.0
var _done := false
var _strips: Array[MeshInstance3D] = []
var _look: StandardMaterial3D


static func spawn(parent: Node, at: Vector3, yaw: float, delay: float, hit: HitInfo) -> ThornLattice:
	var lattice := ThornLattice.new()
	lattice._hit = hit
	lattice._delay = delay
	parent.add_child(lattice)
	lattice.global_position = at
	lattice.rotation.y = yaw
	lattice.add_to_group(&"boss_effects")
	return lattice


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = StandardMaterial3D.new()
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.albedo_color = Color(Settings.warning_colour(), 0.2)
	for i in range(-3, 4):
		var strip := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(WIDTH, LENGTH)
		strip.mesh = plane
		strip.material_override = _look
		strip.position = Vector3(i * SPACING, 0.05, 0)
		add_child(strip)
		_strips.append(strip)


## True on a line, false in a gap.
func is_deadly(point: Vector3) -> bool:
	var across := to_local(point).x
	return absf(across - roundf(across / SPACING) * SPACING) < WIDTH * 0.5 + 0.15


func _physics_process(raw_delta: float) -> void:
	_age += raw_delta * GameFeel.enemy_tempo
	if not _done:
		_look.albedo_color.a = lerpf(0.18, 0.75, _age / _delay)
		if _age >= _delay:
			_done = true
			_strike()
	elif _age > _delay + 0.5:
		queue_free()


func _strike() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if is_deadly(player.global_position) and player.global_position.y < global_position.y + 0.9:
		player.hurtbox.receive(_hit)
	Sfx.play(&"crack", player.global_position, 4.0, 0.9)
	GameFeel.shake(0.35)
	_look.albedo_color.a = 0.0
	for strip in _strips:
		for k in 11:
			Toon.part(strip, Toon.cone(0.22, 0.0, 1.5), Color("7a4a5a"), Vector3(0.3 * (k % 2 * 2 - 1), 0.6, (k - 5) * 2.7), Vector3(0, 0, 14 * (k % 2 * 2 - 1)))
