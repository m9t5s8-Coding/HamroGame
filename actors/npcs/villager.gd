class_name Villager
extends Npc
## Lives by a timetable from data/npcs.json: hour, place, and where to go when it rains.

const WALK := 1.7
const FAR_AWAY := 70.0

var schedule: Array = []
var rain_place := ""
var lines: Array = []
## "shop" adds a choice that opens the stall.
var trade := ""
var pace := WALK

var _place := ""
var _route: Array[Vector2] = []
var _wander_wait := 0.0
var _told: Dictionary[int, int] = {}
var _stride := 0.0
var _moved_aside := false


func setup(id: String, data: Dictionary) -> void:
	npc_id = id
	display_name = data.name
	dialogue = data.get("dialogue", "")
	coat = Color(str(data.coat))
	hair = Color(str(data.hair))
	skin = Color(str(data.skin))
	scarf = Color(str(data.get("scarf", "c8965a")))
	height = data.get("height", 1.0)
	one_handed = data.get("one_handed", false)
	beard = data.get("beard", false)
	pace = data.get("pace", WALK)
	schedule = data.schedule
	rain_place = data.get("rain", "")
	lines = data.get("lines", [])
	trade = data.get("trade", "")


func _ready() -> void:
	solid = false
	super()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_place = _wanted_place()
	_arrive_at_once()


func _process(delta: float) -> void:
	var wanted := _wanted_place()
	if wanted != _place:
		_place = wanted
		if _near_player(FAR_AWAY):
			_set_out(Tolli.place(_place))
		else:
			_arrive_at_once()
	var busy := _near_player(3.5) and _player.state == Player.State.TALK
	if _route.is_empty() or busy:
		_stride = 0.0
		if _place.begins_with("wander") and not busy:
			_wander(delta)
		_look_at_player(delta)
	else:
		_walk(delta)
	_step_aside(delta)
	for i in 2:
		_legs[i].rotation.x = sin(_stride) * 0.55 * (1.0 if i == 0 else -1.0)
	_breathe()
	var indoors := _place.begins_with("in:") and _route.is_empty()
	visible = not indoors
	use.enabled = not indoors


func current_place() -> String:
	return _place


func _wanted_place() -> String:
	if WorldSky.raining_here and rain_place:
		return rain_place
	var found: String = schedule.back()[1]
	for entry: Array in schedule:
		if GameState.hour >= float(entry[0]):
			found = entry[1]
	return found


func _arrive_at_once() -> void:
	_route.clear()
	_stand(Tolli.place(_place))
	_face_centre()


func _set_out(to: Vector2) -> void:
	_route = Tolli.route(Vector2(position.x, position.z), to)


func _wander(delta: float) -> void:
	_wander_wait -= delta
	if _wander_wait <= 0.0:
		_wander_wait = randf_range(2.0, 6.0)
		_set_out(Tolli.ring_point(randi() % Tolli.RING))


## Makes room when the player pushes past, then goes back.
func _step_aside(delta: float) -> void:
	if visible and _near_player(0.8):
		var away := Vector2(position.x - _player.global_position.x, position.z - _player.global_position.z)
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		# Slightly to one side, so nobody is pushed along in front of the player.
		_stand(Vector2(position.x, position.z) + away.normalized().rotated(0.9) * 5.0 * delta)
		_moved_aside = true
	elif _moved_aside and not _near_player(2.5):
		_moved_aside = false
		if _route.is_empty() and not _place.begins_with("wander"):
			_route = [Tolli.place(_place)]


func _walk(delta: float) -> void:
	var here := Vector2(position.x, position.z)
	var step := _route[0] - here
	if step.length() < 0.15:
		_route.pop_front()
		if _route.is_empty():
			_face_centre()
		return
	_stand(here + step.limit_length(pace * delta))
	_stride += delta * pace * 5.0
	rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.y), 1.0 - exp(-10.0 * delta))


func _stand(at: Vector2) -> void:
	position = ValleyShape.ground(at.x, at.y)
	position.y = maxf(position.y, Tolli.floor_height(at))


func _face_centre() -> void:
	_home_yaw = atan2(position.x, position.z)


## The first matching group of lines wins, and its lines take turns.
func _talk() -> void:
	if dialogue:
		EventBus.dialogue_requested.emit(dialogue)
		return
	for i in lines.size():
		var group: Dictionary = lines[i]
		if group.has("if") and not Quests.check(group["if"]):
			continue
		var turn: int = _told.get(i, 0)
		_told[i] = turn + 1
		var node := {"text": group.say[turn % group.say.size()], "choices": [{"text": group.get("reply", "Goodbye.")}]}
		if trade:
			node.choices.append({"text": "Show me what you have.", "do": "trade:" + trade})
		if group.has("do"):
			node["do"] = group["do"]
		EventBus.dialogue_requested.emit({"speaker": display_name, "start": [{"go": "only"}], "nodes": {"only": node}})
		return
