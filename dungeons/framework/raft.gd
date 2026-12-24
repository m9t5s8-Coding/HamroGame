class_name Raft
extends AnimatableBody3D
## Floats on a Basin and carries the player.

var basin: Basin
var size := Vector3(6, 0.5, 10)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	var planks := roundi(size.z / 1.25)
	for i in planks:
		var tint := Color("a97a4c") if i % 2 else Color("9a6c42")
		Toon.part(self, Props.box_mesh(Vector3(size.x, size.y, size.z / planks - 0.08)), tint, Vector3(0, 0, (i + 0.5) * size.z / planks - size.z * 0.5))
	for side: float in [-1.0, 1.0]:
		Toon.part(self, Toon.capsule(0.32, size.z), Color("6b4630"), Vector3(side * size.x * 0.36, -0.35, 0), Vector3(90, 0, 0))
	position.y = basin.surface_height()


func _physics_process(_delta: float) -> void:
	position.y = basin.surface_height()


func top() -> float:
	return global_position.y + size.y * 0.5
