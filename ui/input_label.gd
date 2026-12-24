class_name InputLabel
## Short names for the button an action is on, for the device used last.

const PAD: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_DOWN: "Down", JOY_BUTTON_DPAD_LEFT: "Left", JOY_BUTTON_DPAD_RIGHT: "Right",
}
const MOUSE: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5", MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
}

static var using_pad := false


## Call with every input event, so prompts follow the device in use.
static func notice(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		using_pad = false


static func of(action: StringName) -> String:
	var fallback := ""
	for event in InputMap.action_get_events(action):
		var text := describe(event)
		var is_pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
		if is_pad == using_pad:
			return text
		fallback = text
	return fallback


static func describe(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		return PAD.get(event.button_index, "Button %d" % event.button_index)
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
		return "Stick"
	if event is InputEventMouseButton:
		return MOUSE.get(event.button_index, "Mouse %d" % event.button_index)
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if DisplayServer.get_name() != "headless" and event.physical_keycode:
			var local := DisplayServer.keyboard_get_keycode_from_physical(code)
			code = local if local else code
		return OS.get_keycode_string(code)
	return "?"


## Replaces {action} in a text with the button's name.
static func fill(text: String) -> String:
	for action in Settings.ACTIONS:
		text = text.replace("{%s}" % action, of(action))
	if using_pad:
		return text.replace("{move}", "Left stick").replace("{look}", "right stick")
	var keys := "".join([&"move_forward", &"move_left", &"move_back", &"move_right"].map(func(a: StringName) -> String: return of(a)))
	return text.replace("{move}", keys).replace("{look}", "mouse")
