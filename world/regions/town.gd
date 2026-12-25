class_name Town
extends RefCounted
## Where people in a village can go, and how they walk there. Everyone uses a ring round
## the middle, which keeps them clear of the buildings.

var places: Dictionary[String, Vector2] = {}
var ring := 8
var ring_radius := 9.0
var centre := Vector2.ZERO
## Vector2 to Vector3: where feet stand.
var ground: Callable


func place(id: String) -> Vector2:
	return places[id]


func ring_point(i: int) -> Vector2:
	return centre + Vector2.from_angle(TAU * i / ring) * ring_radius


func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var first := _nearest(from)
	var steps := posmod(_nearest(to) - first, ring)
	var direction := 1
	if steps > ring / 2:
		steps = ring - steps
		direction = -1
	if from.distance_to(to) > 5.0:
		for i in steps + 1:
			points.append(ring_point(first + i * direction))
	points.append(to)
	return points


func _nearest(point: Vector2) -> int:
	return posmod(roundi((point - centre).angle() / TAU * ring), ring)
