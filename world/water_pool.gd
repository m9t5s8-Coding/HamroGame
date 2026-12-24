@tool
class_name WaterPool
extends Node3D
## Round standing water. Counts as permanent Tide, and lifts floor effects to its surface.

const SHADER := preload("res://shaders/water.gdshader")

static var _pools: Array[WaterPool] = []

@export var radius := 14.0
@export var depth := 0.3
## Off where a larger sheet, such as the river, is drawn separately.
@export var show_sheet := true


static func at(point: Vector3) -> WaterPool:
	for pool in _pools:
		var offset := point - pool.global_position
		if Vector2(offset.x, offset.z).length() <= pool.radius and offset.y > -0.5 and offset.y < pool.depth + 1.0:
			return pool
	return null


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
	plane.size = Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = -1
	var sheet := MeshInstance3D.new()
	sheet.mesh = plane
	sheet.material_override = material
	sheet.position.y = depth
	add_child(sheet, false, Node.INTERNAL_MODE_FRONT)
