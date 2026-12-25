extends Node
## Layered music. All layers of a theme play in step; only their volumes change.
## The files are made by tools/bake_music.py.

const THEMES: Dictionary[StringName, Array] = {
	&"valley": ["valley_base", "valley_tune",
			"valley_ending", "valley_fight"],
	&"cistern": ["cistern_1", "cistern_2",
			"cistern_3", "cistern_4"],
	&"mossgrave": ["moss_strings", "moss_voices", "moss_answer", "moss_fight"],
	&"choir": ["choir_floor", "choir_low", "choir_middle", "choir_high"],
	&"sylvane": ["sylvane_1", "sylvane_2", "sylvane_3"],
	&"ondru": ["ondru_1", "ondru_2", "ondru_3"],
}
const FOLDER := "res://audio/music/%s.ogg"
const SILENT := -60.0
const FADE := 24.0
const FIGHT_LAYER := 3

var theme: StringName = &""
## Wanted volume of each layer, 0 to 1.
var wanted: Array[float] = []

var _player: AudioStreamPlayer
var _stream: AudioStreamSynchronized
var _levels: Array[float] = []
var _look := 0.0
var _leaving := false
## Held almost silent, for a Fermata.
var _ducked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = &"Music"
	add_child(_player)


func _exit_tree() -> void:
	_player.stop()
	_player.stream = null


## Layers beyond the first `layers` start silent.
func play(id: StringName, layers := 1) -> void:
	if theme == id and not _leaving:
		set_layers(layers)
		return
	theme = id
	_leaving = false
	_ducked = false
	_stream = AudioStreamSynchronized.new()
	_stream.stream_count = THEMES[id].size()
	wanted.clear()
	_levels.clear()
	for i in THEMES[id].size():
		var layer: AudioStreamOggVorbis = load(FOLDER % THEMES[id][i])
		layer.loop = true
		_stream.set_sync_stream(i, layer)
		_stream.set_sync_stream_volume(i, SILENT)
		_levels.append(SILENT)
		wanted.append(0.0)
	set_layers(layers)
	_player.stream = _stream
	_player.play()


func stop() -> void:
	_leaving = true
	wanted.fill(0.0)


func set_ducked(on: bool) -> void:
	_ducked = on


func set_layers(count: int) -> void:
	for i in wanted.size():
		wanted[i] = 1.0 if i < count else 0.0


func set_layer(index: int, on: bool) -> void:
	if index < wanted.size() and not _leaving:
		wanted[index] = 1.0 if on else 0.0


func _process(delta: float) -> void:
	if _stream == null or not _player.playing:
		return
	# Real seconds, so hit-stop never touches the music.
	var step := FADE * delta / maxf(Engine.time_scale, 0.01)
	var quiet := true
	for i in wanted.size():
		_levels[i] = move_toward(_levels[i], -4.0 if wanted[i] > 0.0 else SILENT, step)
		_stream.set_sync_stream_volume(i, _levels[i])
		quiet = quiet and _levels[i] <= SILENT
	_player.volume_db = move_toward(_player.volume_db, -40.0 if _ducked else 0.0, step * 4.0)
	if _leaving and quiet:
		_player.stop()
		theme = &""
	_look -= delta
	if theme in [&"valley", &"mossgrave"] and _look <= 0.0:
		_look = 0.4
		set_layer(FIGHT_LAYER, _is_real_fight())


## One stray Puddlekin does not change the music.
func _is_real_fight() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return false
	var near := 0
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.global_position.distance_to(player.global_position) < 15.0:
			near += 1
	return near >= 2
