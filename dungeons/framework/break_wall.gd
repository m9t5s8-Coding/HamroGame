class_name BreakWall
extends Node3D
## A false wall. It hums a little off-key, and a heavy blow brings it down.

signal broken

var flag: StringName
var size := Vector3(3, 4.6, 0.8)
var player: Player

var _hum := 1.0


func _ready() -> void:
	if GameState.has_flag(flag):
		queue_free()
		return
	DungeonKit.block(self, Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x * 0.5, size.y, size.z * 0.5), DungeonKit.wall_colour.lightened(0.06))
	for i in 3:
		Toon.part(self, Props.box_mesh(Vector3(0.05, 1.1, size.z + 0.06)), Color("20202c"), Vector3(-0.5 + i * 0.45, 1.4 + i * 0.5, 0), Vector3(0, 0, 25 - i * 22))
	var box := Hurtbox.new()
	box.team = Hurtbox.Team.ENEMY
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size + Vector3(0.2, 0, 1.0)
	shape.shape = form
	shape.position.y = size.y * 0.5
	box.add_child(shape)
	add_child(box)
	box.hit_received.connect(_on_hit)


func _on_hit(hit: HitInfo) -> void:
	if not hit.heavy:
		Sfx.play(&"clang", global_position, -6.0, 0.6)
		return
	GameState.set_flag(flag)
	Sfx.play(&"hit_big", global_position, 6.0, 0.6)
	GameFeel.shake(0.6)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 1.5, DungeonKit.wall_colour.lightened(0.3), 40, 8.0, 0.2)
	broken.emit()
	queue_free()


func _process(delta: float) -> void:
	_hum -= delta
	if _hum <= 0.0:
		_hum = 2.6
		if player.global_position.distance_to(global_position) < 11.0:
			Sfx.play(&"voice_mid", global_position, -8.0, 0.93)
