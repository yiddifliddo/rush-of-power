extends Node
## Rush of Power v0.2.3 - controls (autoloaded as "GameInput").
##
## Registers every game action at start-up, so a controller, a keyboard and a
## mouse all work without hand-editing project.godot, and handles the
## Batocera-style quit combo (Hotkey/Select + Start).

const STICK_DEADZONE := 0.2

signal device_changed(using_gamepad: bool)

var using_gamepad := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind("map_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP])
	_bind("map_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN])
	_bind("map_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT])
	_bind("map_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT])
	_bind("select", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A])
	_bind("back", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B])
	_bind("menu", [KEY_P, KEY_F10], [JOY_BUTTON_START])
	_bind("map_view", [KEY_TAB, KEY_V], [JOY_BUTTON_Y])
	_bind("recenter", [KEY_HOME, KEY_C], [JOY_BUTTON_X])
	_bind("diplomacy", [KEY_G], [JOY_BUTTON_BACK])
	_bind("tab_prev", [KEY_Q, KEY_PAGEUP], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("tab_next", [KEY_E, KEY_PAGEDOWN], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("region_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("region_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("zoom_in", [KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP, KEY_R], [])
	_bind("zoom_out", [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN, KEY_F], [])
	_bind_axis("zoom_in", JOY_AXIS_TRIGGER_RIGHT)
	_bind_axis("zoom_out", JOY_AXIS_TRIGGER_LEFT)
	_bind("toggle_fullscreen", [KEY_F11], [])
	# Menus: make sure the controller confirms with A and backs out with B.
	_bind("ui_accept", [], [JOY_BUTTON_A])
	_bind("ui_cancel", [], [JOY_BUTTON_B])


func _bind(action: StringName, keys: Array, buttons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.device = -1
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		jb.device = -1
		InputMap.action_add_event(action, jb)


func _bind_axis(action: StringName, axis: JoyAxis) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	var jm := InputEventJoypadMotion.new()
	jm.axis = axis
	jm.axis_value = 1.0
	jm.device = -1
	InputMap.action_add_event(action, jm)


func _input(event: InputEvent) -> void:
	# Hotkey + Start quits straight back to Batocera, from any screen.
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if Input.is_joy_button_pressed(event.device, JOY_BUTTON_BACK) \
				or Input.is_joy_button_pressed(event.device, JOY_BUTTON_GUIDE):
			get_viewport().set_input_as_handled()
			get_tree().quit()
			return
	# Batocera's exit hotkey for Ports sends Alt+F4.
	if event is InputEventKey and event.pressed and event.keycode == KEY_F4 and event.alt_pressed:
		get_viewport().set_input_as_handled()
		get_tree().quit()
		return
	if event.is_action_pressed("toggle_fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
		return
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	var kbm := event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion
	if pad and not using_gamepad:
		using_gamepad = true
		device_changed.emit(true)
	elif kbm and using_gamepad:
		using_gamepad = false
		device_changed.emit(false)


## A stick's position from whichever connected controller is pushed hardest,
## with a dead-zone and a smooth ramp just past it.
func stick(axis_x: JoyAxis, axis_y: JoyAxis) -> Vector2:
	var best := Vector2.ZERO
	for d in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(d, axis_x), Input.get_joy_axis(d, axis_y))
		if v.length() > best.length():
			best = v
	var mag := best.length()
	if mag < STICK_DEADZONE:
		return Vector2.ZERO
	var t := clampf((mag - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	return best / mag * t * t
