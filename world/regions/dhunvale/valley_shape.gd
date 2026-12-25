class_name ValleyShape
## The form of Dhunvale as plain maths: heights and ground types at any point.
## North is -Z. The valley falls from the northern hillside to the river Anhad.

const EXTENT := 190.0
const VILLAGE_HEIGHT := 12.0
const RIVER_LEVEL := 1.0
const EDGE := 168.0

const GATE := Vector2(-20, -136)
const KITE_HILL := Vector2(105, -15)
const KITE_ROCK := Vector2(31, -26)

## Canal: x, z, height of its bed.
const CANAL: Array[Vector3] = [
	Vector3(-20, -122, 18.4), Vector3(-14, -100, 16.9), Vector3(-26, -70, 14.8), Vector3(-20, -40, 12.7),
	Vector3(-15, -14, 10.2), Vector3(-15, 24, 9.8), Vector3(-8, 55, 6.1), Vector3(4, 85, 4.0), Vector3(8, 122, 0.4),
]
const CANAL_WATER := 0.9

## Level ground for fights and landmarks: x, z, radius.
const FLATS: Array[Vector3] = [
	Vector3(-20, -132, 11), Vector3(2, -62, 13), Vector3(8, -104, 13), Vector3(-85, 15, 14),
	Vector3(45, 92, 15), Vector3(76, 98, 13), Vector3(105, -15, 11), Vector3(-72, -62, 7),
	Vector3(72, 62, 7), Vector3(-95, 62, 7), Vector3(31, -26, 9), Vector3(-50, 88, 7), Vector3(66, -72, 7),
	Vector3(-122, -22, 5), Vector3(122, 44, 5),
]
const PATHS: Array[Array] = [
	[Vector2(0, 0), Vector2(-4.5, -9), Vector2(-7.5, -18), Vector2(-8, -36), Vector2(-4, -60), Vector2(2, -90), Vector2(-6, -118), Vector2(-20, -134)],
	[Vector2(0, 0), Vector2(16, 3), Vector2(36, 5), Vector2(70, -4), Vector2(103, -14)],
	[Vector2(0, 0), Vector2(6, 15), Vector2(6, 34), Vector2(22, 64), Vector2(42, 88)],
	[Vector2(0, 0), Vector2(-15, 0), Vector2(-40, 4), Vector2(-84, 14)],
	[Vector2(16, 3), Vector2(20, -10), Vector2(27, -20)],
	[Vector2(42, 88), Vector2(32, 98), Vector2(26, 110)],
]
## Barley fields: x, z, half width, half depth.
const FIELDS: Array[Vector4] = [
	Vector4(-56, -16, 12, 11), Vector4(-56, 26, 12, 13), Vector4(54, 24, 13, 10), Vector4(-52, -42, 10, 8),
]

static var _noise: FastNoiseLite


static func height(x: float, z: float) -> float:
	var h := _hills(x, z)
	for flat in FLATS:
		var away := Vector2(x - flat.x, z - flat.y).length()
		if away < flat.z + 9.0:
			h = lerpf(_hills(flat.x, flat.y), h, smoothstep(flat.z, flat.z + 9.0, away))
	var from_centre := Vector2(x, z).length()
	if from_centre < 52.0:
		h = lerpf(VILLAGE_HEIGHT, h, smoothstep(35.0, 52.0, from_centre))
	# The canal has steep stone sides in the village and soft ones outside.
	var canal := canal_at(x, z)
	if canal.x < 8.0:
		h = lerpf(canal.y, h, smoothstep(3.0, 4.6 if from_centre < 34.0 else 7.0, canal.x))
	return lerpf(h, 0.1, smoothstep(112.0, 126.0, z) * (1.0 - smoothstep(152.0, 160.0, z)))


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


## Distance to the canal's centre line, and the height of its bed there.
static func canal_at(x: float, z: float) -> Vector2:
	var best := Vector2(1000.0, 0.0)
	var point := Vector2(x, z)
	for i in CANAL.size() - 1:
		var a := CANAL[i]
		var b := CANAL[i + 1]
		if z < a.y - 10.0 or z > b.y + 10.0:
			continue
		var from := Vector2(a.x, a.y)
		var line := Vector2(b.x, b.y) - from
		var t := clampf((point - from).dot(line) / line.length_squared(), 0.0, 1.0)
		var away := point.distance_to(from + line * t)
		if away < best.x:
			best = Vector2(away, lerpf(a.z, b.z, t))
	return best


static func path_distance(x: float, z: float) -> float:
	var best := 1000.0
	var point := Vector2(x, z)
	for path in PATHS:
		for i in path.size() - 1:
			best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])))
	return best


static func in_field(x: float, z: float) -> bool:
	for field in FIELDS:
		if absf(x - field.x) < field.z and absf(z - field.y) < field.w:
			return true
	return false


static func _hills(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 7
		_noise.frequency = 0.014
		_noise.fractal_octaves = 3
	var h := 12.0 - z * 0.07 + _noise.get_noise_2d(x, z) * 5.0
	# Kite Hill in the east.
	h += 21.0 * exp(-Vector2(x, z).distance_squared_to(KITE_HILL) / (2.0 * 30.0 * 30.0))
	# Western slopes step down in terraces.
	if x < -38.0:
		var rise := h + (-38.0 - x) * 0.1
		var stepped := (floorf(rise / 1.6) + smoothstep(0.72, 1.0, fposmod(rise, 1.6) / 1.6)) * 1.6
		h = lerpf(h, stepped, smoothstep(38.0, 48.0, -x))
	# Cliffs behind the gate, and mountains all the way round.
	h += smoothstep(-139.0, -152.0, z) * 24.0
	h += smoothstep(158.0, 184.0, Vector2(x, z).length()) * 34.0
	return h
