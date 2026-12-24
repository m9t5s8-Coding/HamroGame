class_name Stillgate
extends Node3D
## A bronze arch holding a sheet of motionless water.

signal entered

@export_file("*.tscn") var destination := ""
@export var open_prompt := "Ring the gate"

var is_open := false

var _sheet: MeshInstance3D
var _use: Interactable


func _ready() -> void:
	var bronze := Color("5f5236")
	for side: float in [-1.0, 1.0]:
		Toon.part(self, Toon.cone(0.32, 0.24, 3.6), bronze, Vector3(1.5 * side, 1.8, 0))
		Toon.part(self, Toon.cone(0.42, 0.36, 0.4), Color("d79a4e"), Vector3(1.5 * side, 0.2, 0))
	for i in 9:
		var angle := PI * i / 8.0
		Toon.part(self, Toon.sphere(0.34), bronze, Vector3(cos(angle) * 1.5, 3.5 + sin(angle) * 0.9, 0))
	Toon.part(self, Toon.cone(0.24, 0.1, 0.34), Color("d79a4e"), Vector3(0, 3.95, 0))
	_sheet = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.7, 3.7)
	_sheet.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/still_water.gdshader")
	_sheet.material_override = material
	_sheet.position = Vector3(0, 1.9, 0)
	add_child(_sheet)
	# Solid, so the camera stops in front of the arch instead of inside it.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.8, 4.8, 0.8)
	shape.shape = box
	shape.position.y = 2.4
	body.add_child(shape)
	add_child(body)
	_use = Interactable.new()
	_use.interacted.connect(_on_used)
	add_child(_use)
	set_open(is_open)


func set_open(open: bool) -> void:
	is_open = open
	if _use:
		_use.prompt = open_prompt if open else "Listen"
		_sheet.set_instance_shader_parameter("awake", 1.0 if open else 0.0)


func _on_used(_player: Player) -> void:
	if is_open:
		entered.emit()
	else:
		Sfx.play(&"clang", global_position, -8.0, 0.5)
		EventBus.notice.emit("It does not answer yet")
