class_name HealthComponent
extends Node

signal changed(current: float, maximum: float)
signal died

@export var maximum := 100.0

var current := 0.0
var is_dead := false


func _ready() -> void:
	reset(maximum)


func reset(new_maximum := maximum) -> void:
	maximum = new_maximum
	current = maximum
	is_dead = false
	changed.emit(current, maximum)


func damage(amount: float) -> void:
	if is_dead:
		return
	current = maxf(current - amount, 0.0)
	changed.emit(current, maximum)
	if current <= 0.0:
		is_dead = true
		died.emit()


func heal(amount: float) -> void:
	if not is_dead:
		current = minf(current + amount, maximum)
		changed.emit(current, maximum)


## Changes the maximum and keeps the same share of health.
func rescale(new_maximum: float) -> void:
	var share := ratio()
	maximum = new_maximum
	current = maximum * share
	changed.emit(current, maximum)


func ratio() -> float:
	return current / maximum
