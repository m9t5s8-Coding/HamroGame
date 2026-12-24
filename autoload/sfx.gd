extends Node
## Placeholder sounds synthesised at startup, so the prototype needs no audio files.
## Swap the entries in _streams for real recordings later; callers will not change.

const RATE := 22050
const VOICES := 16

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _players: Array[AudioStreamPlayer3D] = []
var _next := 0


func _ready() -> void:
	_streams = {
		&"swing": _make(0.16, func(t: float, n: float) -> float: return n * sin(PI * t / 0.16) * 0.35, 0.25),
		&"hit": _make(0.16, func(t: float, n: float) -> float:
			return (sin(TAU * (190.0 - 500.0 * t) * t) * 0.8 + n * 0.5 * exp(-t * 70.0)) * exp(-t * 26.0)),
		&"hit_big": _make(0.32, func(t: float, n: float) -> float:
			return (sin(TAU * (120.0 - 150.0 * t) * t) + n * 0.6 * exp(-t * 45.0)) * exp(-t * 13.0)),
		&"hurt": _make(0.22, func(t: float, n: float) -> float:
			return (sin(TAU * (260.0 - 500.0 * t) * t) * 0.6 + n * 0.25) * exp(-t * 16.0)),
		&"dash": _make(0.22, func(t: float, n: float) -> float: return n * sin(PI * t / 0.22) * 0.5, 0.12),
		&"jump": _make(0.12, func(t: float, _n: float) -> float:
			return sin(TAU * (260.0 + 900.0 * t) * t) * 0.3 * (1.0 - t / 0.12)),
		&"splash": _make(0.5, func(t: float, n: float) -> float:
			return n * exp(-t * 8.0) * 0.9 + sin(TAU * (420.0 + 700.0 * sin(t * 40.0)) * t) * 0.12 * exp(-t * 9.0), 0.2),
		&"tell": _make(0.3, func(t: float, _n: float) -> float:
			return sin(TAU * (380.0 + 700.0 * t) * t) * 0.4 * sin(PI * t / 0.3)),
		&"tell_heavy": _make(0.7, func(t: float, _n: float) -> float:
			return sin(TAU * (150.0 + 260.0 * t) * t) * 0.6 * sin(PI * t / 0.7)),
		&"bell": _make(1.4, func(t: float, _n: float) -> float:
			return (sin(TAU * 523.0 * t) * 0.5 + sin(TAU * 1255.0 * t) * 0.25 * exp(-t * 3.0)
				+ sin(TAU * 1977.0 * t) * 0.15 * exp(-t * 6.0)) * exp(-t * 3.2)),
		&"zap": _make(0.3, func(t: float, n: float) -> float:
			return (signf(sin(TAU * (90.0 + 60.0 * sin(t * 90.0)) * t)) * 0.35 + n * 0.5) * exp(-t * 12.0), 0.7),
		&"wind": _make(0.6, func(t: float, n: float) -> float: return n * sin(PI * t / 0.6) * 0.6, 0.06),
		&"clang": _make(0.35, func(t: float, n: float) -> float:
			return (sin(TAU * 830.0 * t) * 0.4 + sin(TAU * 1410.0 * t) * 0.3 + n * 0.4 * exp(-t * 80.0)) * exp(-t * 14.0)),
		&"parry": _make(0.7, func(t: float, n: float) -> float:
			return (sin(TAU * 1046.0 * t) * 0.5 + sin(TAU * 2093.0 * t) * 0.25 + n * 0.3 * exp(-t * 60.0)) * exp(-t * 7.0)),
		&"toll": _make(2.4, func(t: float, n: float) -> float:
			return (sin(TAU * 98.0 * t) * 0.6 + sin(TAU * 235.0 * t) * 0.3 * exp(-t * 2.0)
				+ sin(TAU * 371.0 * t) * 0.2 * exp(-t * 4.0) + n * 0.4 * exp(-t * 60.0)) * exp(-t * 1.6)),
		&"drink": _make(0.5, func(t: float, _n: float) -> float:
			return sin(TAU * (300.0 + 260.0 * absf(sin(t * 19.0))) * t) * 0.3 * absf(sin(t * 19.0)) * (1.0 - t * 2.0)),
		&"pop": _make(0.25, func(t: float, n: float) -> float:
			return sin(TAU * (300.0 + 1800.0 * t) * t) * 0.5 * exp(-t * 10.0) + n * 0.1 * exp(-t * 30.0)),
	}
	for i in VOICES:
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 9.0
		player.max_distance = 60.0
		add_child(player)
		_players.append(player)


func play(id: StringName, at: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _streams[id]
	player.global_position = at
	player.volume_db = volume_db
	player.pitch_scale = pitch * randf_range(0.95, 1.05)
	player.play()


## Endless noise, for rain and running water.
func loop_stream(smoothing: float) -> AudioStreamWAV:
	var stream := _make(3.0, func(_t: float, n: float) -> float: return n * 0.4, smoothing)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 3 * RATE - 220
	return stream


## smoothing below 1 low-passes the noise input, turning hiss into air or water.
func _make(length: float, wave: Callable, smoothing := 1.0) -> AudioStreamWAV:
	var count := int(length * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var noise := 0.0
	for i in count:
		noise = lerpf(noise, randf_range(-1.0, 1.0), smoothing)
		var sample: float = wave.call(float(i) / RATE, noise / sqrt(smoothing))
		var fade := minf(1.0, float(count - i) / 200.0)
		bytes.encode_s16(i * 2, int(clampf(sample * fade, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
