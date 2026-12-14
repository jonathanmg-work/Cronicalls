class_name InputSetup

static func ensure_action(action: String, key: int, pad_button: int = -1) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var k := InputEventKey.new()
	k.physical_keycode = key
	InputMap.action_add_event(action, k)
	if pad_button >= 0:
		var pad := InputEventJoypadButton.new()
		pad.button_index = pad_button
		InputMap.action_add_event(action, pad)

static func has_kind(action: String, kind: String) -> bool:
	for e in InputMap.action_get_events(action):
		if kind == "pad" and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
			return true
		if kind == "mouse" and e is InputEventMouseButton:
			return true
	return false

# Solo añaden un control si la acción todavía no tiene uno de ese tipo,
# así se respeta lo que la persona ya haya configurado en el Input Map.
static func add_pad_button(action: String, button: int) -> void:
	if InputMap.has_action(action) and not has_kind(action, "pad"):
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)

static func add_pad_axis(action: String, axis: int, value: float) -> void:
	if InputMap.has_action(action) and not has_kind(action, "pad"):
		var ev := InputEventJoypadMotion.new()
		ev.axis = axis
		ev.axis_value = value
		InputMap.action_add_event(action, ev)

static func add_mouse_button(action: String, button: int) -> void:
	if InputMap.has_action(action) and not has_kind(action, "mouse"):
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)

static func ensure_axis_action(action: String, axis: int, value: float, deadzone: float = 0.3) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, deadzone)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)
