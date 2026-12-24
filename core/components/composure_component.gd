class_name ComposureComponent
extends Node
## Stagger bar. When it empties the owner is in an Opening and takes extra damage.

signal opened
signal closed

@export var maximum := 40.0
@export var opening_time := 3.0
@export var regen_delay := 4.0
@export var regen_per_second := 20.0
## Extra maximum after each Opening, so bosses cannot be locked down. Stops after three.
@export var growth_per_opening := 0.0

var current := 0.0
var is_open := false

var _timer := 0.0
var _base_maximum := 0.0
var _openings := 0


func _ready() -> void:
	reset()


func reset() -> void:
	_base_maximum = maximum
	_openings = 0
	current = maximum
	is_open = false
	_timer = 0.0


func damage(amount: float) -> void:
	if is_open or amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	_timer = regen_delay
	if current <= 0.0:
		is_open = true
		_timer = opening_time
		opened.emit()


func ratio() -> float:
	return current / maximum


func _physics_process(delta: float) -> void:
	_timer = maxf(_timer - delta, 0.0)
	if _timer > 0.0:
		return
	if is_open:
		is_open = false
		_openings = mini(_openings + 1, 3)
		maximum = _base_maximum * (1.0 + growth_per_opening * _openings)
		current = maximum
		closed.emit()
	else:
		current = minf(current + regen_per_second * delta, maximum)
