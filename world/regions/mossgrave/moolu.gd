class_name Moolu
extends Node3D
## A shy, long-nosed grazer. Walk quietly behind it and it leads you to its food.

signal arrived

const PACE := 2.3
const SHY := 5.0

var trail: Array[Vector2] = []
var player: Player

var _next := 0
var _scared := 0.0
var _stride := 0.0
var _legs: Array[Node3D] = []
var _nose: Node3D
var _body: Node3D
var _there := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(&"listeners")
	_body = Node3D.new()
	add_child(_body)
	var hide_colour := Color("7a6f8c")
	Toon.part(_body, Toon.sphere(0.62), hide_colour, Vector3(0, 0.95, 0.1), Vector3.ZERO, Vector3(0.85, 0.8, 1.35))
	Toon.part(_body, Toon.sphere(0.5), Color("e8dcc4"), Vector3(0, 1.0, 0.45), Vector3.ZERO, Vector3(0.95, 0.85, 0.7))
	Toon.part(_body, Toon.sphere(0.36), hide_colour, Vector3(0, 1.15, -0.85))
	_nose = Node3D.new()
	_nose.position = Vector3(0, 1.08, -1.12)
	_body.add_child(_nose)
	Toon.part(_nose, Toon.capsule(0.11, 0.55), hide_colour, Vector3(0, -0.12, -0.14), Vector3(50, 0, 0))
	for side: float in [-1.0, 1.0]:
		Toon.part(_body, Toon.cone(0.12, 0.02, 0.3), hide_colour, Vector3(0.22 * side, 1.48, -0.75), Vector3(0, 0, -20 * side))
		Toon.part(_body, Toon.sphere(0.045), Color("20263a"), Vector3(0.27 * side, 1.22, -1.05))
		for end: float in [-0.5, 0.55]:
			var leg := Node3D.new()
			leg.position = Vector3(0.28 * side, 0.65, end)
			_body.add_child(leg)
			Toon.part(leg, Toon.capsule(0.12, 0.7), hide_colour.darkened(0.2), Vector3(0, -0.3, 0))
			_legs.append(leg)


func hear(at: Vector3, reach: float) -> void:
	if reach > SHY and at.distance_to(global_position) < reach:
		_scared = 4.0


func _process(delta: float) -> void:
	_scared = maxf(_scared - delta, 0.0)
	var walking := false
	if _next < trail.size() and _scared <= 0.0 and player.global_position.distance_to(global_position) < 13.0:
		var here := Vector2(position.x, position.z)
		var step := trail[_next] - here
		if step.length() < 0.3:
			_next += 1
		else:
			here += step.limit_length(PACE * delta)
			position = MossShape.ground(here.x, here.y)
			rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.y), 1.0 - exp(-5.0 * delta))
			walking = true
	elif _next >= trail.size() and not _there:
		_there = true
		arrived.emit()
	_stride += delta * 7.0 * float(walking)
	for i in 4:
		_legs[i].rotation.x = sin(_stride + (PI if i in [1, 2] else 0.0)) * 0.45 * float(walking)
	# Head up and still when frightened, nose down when content.
	_nose.rotation.x = lerpf(_nose.rotation.x, 0.9 if _scared > 0.0 else 0.15 * sin(Time.get_ticks_msec() * 0.004), 1.0 - exp(-8.0 * delta))
	_body.scale.y = 0.85 if _scared > 0.0 else 1.0
