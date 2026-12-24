extends Node
## Hit-stop, slow motion and camera shake requests.

signal shake_requested(amount: float)

const STOPPED_SCALE := 0.05
const CLEAR_MOMENT_TEMPO := 0.4

## Speed of enemies and their projectiles. Below 1 during a Clear Moment.
var enemy_tempo := 1.0

var base_time_scale := 1.0:
	set(value):
		base_time_scale = value
		if _stop_left <= 0.0:
			Engine.time_scale = value

## Seconds of real time left in the current hit-stop.
var _stop_left := 0.0
var _tempo_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func hit_stop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_stop_left = maxf(_stop_left, seconds)
	Engine.time_scale = STOPPED_SCALE


func clear_moment(seconds: float) -> void:
	enemy_tempo = CLEAR_MOMENT_TEMPO
	_tempo_left = seconds


func shake(amount: float) -> void:
	shake_requested.emit(amount)


func _process(delta: float) -> void:
	if _tempo_left > 0.0:
		_tempo_left -= delta
		if _tempo_left <= 0.0:
			enemy_tempo = 1.0
	if _stop_left <= 0.0:
		return
	# delta is already slowed by time_scale, so undo that to count real time.
	_stop_left -= delta / Engine.time_scale
	if _stop_left <= 0.0:
		_stop_left = 0.0
		Engine.time_scale = base_time_scale
