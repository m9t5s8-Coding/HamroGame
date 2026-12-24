@tool
class_name WaterPool
extends Node3D
## Round standing water. Counts as permanent Tide, and lifts floor effects to its surface.

const SHADER := preload("res://shaders/water.gdshader")

static var _pools: Array[WaterPool] = []

@export var radius := 14.0
## A rectangle instead of a circle when set.
@export var half_size := Vector2.ZERO
@export var depth := 0.3:
	set(value):
		depth = value
		if _sheet:
			_sheet.position.y = value
## Volt here runs across the whole pool instead of one circle.
@export var conducts := false
## Off where a larger sheet, such as the river, is drawn separately.
@export var show_sheet := true

var _sheet: MeshInstance3D


static func at(point: Vector3) -> WaterPool:
	for pool in _pools:
		var offset := point - pool.global_position
		if pool._covers(offset) and offset.y > -0.5 and offset.y < pool.depth + 1.0:
			return pool
	return null


func _covers(offset: Vector3) -> bool:
	if half_size != Vector2.ZERO:
		return absf(offset.x) <= half_size.x and absf(offset.z) <= half_size.y
	return Vector2(offset.x, offset.z).length() <= radius


## Height at which floor markings should be drawn at this point.
static func surface(point: Vector3) -> Vector3:
	var pool := at(point)
	return Vector3(point.x, pool.global_position.y + pool.depth, point.z) if pool else point


func _enter_tree() -> void:
	_pools.append(self)


func _exit_tree() -> void:
	_pools.erase(self)


func _ready() -> void:
	if not show_sheet:
		return
	var plane := PlaneMesh.new()
	plane.size = half_size * 2.0 if half_size != Vector2.ZERO else Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("round_edge", half_size == Vector2.ZERO)
	material.render_priority = -1
	_sheet = MeshInstance3D.new()
	_sheet.mesh = plane
	_sheet.material_override = material
	_sheet.position.y = depth
	add_child(_sheet, false, Node.INTERNAL_MODE_FRONT)
