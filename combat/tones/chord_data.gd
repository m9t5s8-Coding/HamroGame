class_name ChordData
extends Resource
## What two Tones make when they touch.

enum Behaviour { PULSE, VEIL, STORM, FIREWALK }

@export var id: StringName
@export var display_name := ""
@export var a := Tone.Type.TIDE
@export var b := Tone.Type.VOLT
@export var behaviour := Behaviour.PULSE
@export var shader: Shader
@export var radius := 4.2
@export var duration := 6.0
@export var interval := 1.0
@export var multiplier := 0.25
@export var composure := 14.0
## Share of the player's own maximum health lost per pulse. Chords affect everyone.
@export var self_harm := 0.0


func matches(x: Tone.Type, y: Tone.Type) -> bool:
	return (a == x and b == y) or (a == y and b == x)
