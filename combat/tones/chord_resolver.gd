class_name ChordResolver
## Decides when Tones that touch become a Chord.

const CHORDS: Array[ChordData] = [
	preload("res://data/chords/live_water.tres"),
	preload("res://data/chords/mist_veil.tres"),
	preload("res://data/chords/stormline.tres"),
	preload("res://data/chords/firewalk.tres"),
]
## Fields must come within this share of their combined radius.
const TOUCH := 0.85


static func find(x: Tone.Type, y: Tone.Type) -> ChordData:
	for chord in CHORDS:
		if chord.matches(x, y):
			return chord
	return null


## A field was just laid. Returns the Chord it formed, or null.
static func resolve_field(field: ToneField, caster: Player) -> ChordField:
	field.caster = caster
	for other in ToneField.active():
		var chord := find(field.tone, other.tone)
		if other == field or chord == null:
			continue
		var offset := field.global_position - other.global_position
		if Vector2(offset.x, offset.z).length() < (field.radius + other.radius) * TOUCH:
			other.consume()
			field.consume()
			return ChordField.spawn(field.get_parent(), (field.global_position + other.global_position) * 0.5, chord, caster)
	# Standing water is Tide that is already there.
	var with_water := find(field.tone, Tone.Type.TIDE)
	var pool := WaterPool.at(field.global_position)
	if pool and field.tone == Tone.Type.EMBER:
		field.consume()
		Burst.spawn(field.get_parent(), field.global_position, Color("eef6f4"), 20, 4.0, 0.16)
		EventBus.notice.emit("The water puts it out")
		return null
	if with_water and pool:
		field.consume()
		var spreads := pool.conducts and with_water.behaviour == ChordData.Behaviour.PULSE
		return ChordField.spawn(field.get_parent(), field.global_position, with_water, caster, pool if spreads else null)
	return null


## A Tone arrived at a point without leaving a field, for example a Tone Thread.
static func resolve_touch(point: Vector3, tone: Tone.Type, parent: Node, caster: Player) -> ChordField:
	for other in ToneField.active():
		var chord := find(tone, other.tone)
		if chord and other.contains(point):
			other.consume()
			return ChordField.spawn(parent, other.global_position, chord, caster)
	return null
