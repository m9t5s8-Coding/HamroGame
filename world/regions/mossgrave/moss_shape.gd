class_name MossShape
## The form of Mossgrave as plain maths. The river is south, the sinkhole with the Choir
## Tree is north of the middle, and Kaathu lies between them.

const EXTENT := 180.0
const EDGE := 160.0
const VILLAGE := Vector2(0, 62)
const VILLAGE_HEIGHT := 10.0
const RIVER_LEVEL := 1.0
const SINK := Vector2(0, -58)
const SINK_FLOOR := -4.0
const RIM := 10.0
const RUIN := Vector2(-95, -8)
const DOCK := Vector2(0, 116)
const GATE := Vector2(0, -46)

## Level ground: x, z, radius, height.
const FLATS: Array[Vector4] = [
	Vector4(0, -12, 9, RIM), Vector4(0, 14, 12, 10.5), Vector4(72, 12, 14, 13), Vector4(84, -58, 14, 15),
	Vector4(-95, -8, 34, 12), Vector4(-72, 62, 14, 8), Vector4(-72, -62, 13, 12), Vector4(-116, 58, 7, 11), Vector4(118, -14, 7, 17),
	Vector4(44, -104, 9, 14), Vector4(60, 78, 9, 8),
]
## The high root: x, z along its length. Trees keep clear of it.
const ROOT: Array[Vector2] = [Vector2(27, 40), Vector2(38, 40), Vector2(50, 44), Vector2(64, 46), Vector2(80, 40), Vector2(93, 29)]
const PATHS: Array[Array] = [
	[Vector2(0, 112), Vector2(3, 98), Vector2(0, 78), Vector2(0, 72)],
	[Vector2(-5, 54), Vector2(-9.5, 45), Vector2(-9, 33), Vector2(-1, 22), Vector2(0, 14), Vector2(0, -11)],
	[Vector2(0, 14), Vector2(-34, 6), Vector2(-68, -4), Vector2(-92, -8)],
	[Vector2(-1, 22), Vector2(14, 27), Vector2(34, 28), Vector2(70, 12), Vector2(86, -24), Vector2(84, -56)],
	[Vector2(-92, -8), Vector2(-82, -36), Vector2(-72, -60), Vector2(-58, -58), Vector2(-30, -58)],
	[Vector2(-10, 62), Vector2(-40, 66), Vector2(-70, 62)],
]

static var _noise: FastNoiseLite


static func height(x: float, z: float) -> float:
	var h := _hills(x, z)
	for flat in FLATS:
		var away := Vector2(x - flat.x, z - flat.y).length()
		if away < flat.z + 9.0:
			h = lerpf(flat.w, h, smoothstep(flat.z, flat.z + 9.0, away))
	var home := Vector2(x, z).distance_to(VILLAGE)
	if home < 46.0:
		h = lerpf(VILLAGE_HEIGHT, h, smoothstep(30.0, 46.0, home))
	# The sinkhole drops sheer on every side but the west, where a slope goes down.
	var away := Vector2(x, z).distance_to(SINK)
	if away < 50.0:
		h = lerpf(RIM, h, smoothstep(40.0, 50.0, away))
		h = lerpf(SINK_FLOOR, h, smoothstep(29.0, 34.0, away))
	if x < -18.0 and x > -66.0 and absf(z - SINK.y) < 11.0:
		var slope := lerpf(SINK_FLOOR, 12.0, clampf((-26.0 - x) / 32.0, 0.0, 1.0))
		h = lerpf(slope, h, smoothstep(4.0, 11.0, absf(z - SINK.y)))
	return lerpf(h, 0.1, smoothstep(108.0, 120.0, z) * (1.0 - smoothstep(142.0, 150.0, z)))


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


static func path_distance(x: float, z: float) -> float:
	var best := 1000.0
	var point := Vector2(x, z)
	for path in PATHS:
		for i in path.size() - 1:
			best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])))
	return best


static func root_distance(x: float, z: float) -> float:
	var best := 1000.0
	for i in ROOT.size() - 1:
		best = minf(best, Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), ROOT[i], ROOT[i + 1])))
	return best


static func _hills(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 23
		_noise.frequency = 0.016
		_noise.fractal_octaves = 3
	var h := 11.0 - z * 0.035 + _noise.get_noise_2d(x, z) * 7.0
	h += smoothstep(150.0, 176.0, Vector2(x, z).length()) * 36.0
	return h
