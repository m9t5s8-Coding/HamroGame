@tool
class_name GreyBlock
extends StaticBody3D
## Resizable greybox block. Edit size and colour in the inspector.

@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export var colour := Color("5d7a86"):
	set(value):
		colour = value
		_rebuild()

var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_mesh = MeshInstance3D.new()
	_shape = CollisionShape3D.new()
	add_child(_mesh, false, Node.INTERNAL_MODE_FRONT)
	add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	_rebuild()


func _rebuild() -> void:
	if _mesh == null:
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh.mesh = mesh
	_mesh.material_override = Toon.material(colour, 0.6)
	var shape := BoxShape3D.new()
	shape.size = size
	_shape.shape = shape
