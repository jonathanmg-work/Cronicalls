class_name Controls

# Cómo se apunta el ataque: "keys" (última dirección de movimiento), "mouse" (hacia el cursor),
# "pad" (joystick derecho) o "touch" (apuntado automático al enemigo más cercano).
static var aim_mode := "keys"
static var touch_mode := false

const TOUCH_AIM_RANGE := 180.0

static func setup() -> void:
	var specs := [
		["move_left", KEY_A], ["move_right", KEY_D], ["move_up", KEY_W], ["move_down", KEY_S],
		["attack", KEY_J], ["special", KEY_Q], ["skills", KEY_K], ["use_potion", KEY_R],
		["inventory", KEY_I], ["interact", KEY_E], ["pause", KEY_ESCAPE], ["dodge", KEY_SPACE],
	]
	for s in specs:
		InputSetup.ensure_action(s[0], s[1])
	InputSetup.add_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	InputSetup.add_pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	InputSetup.add_pad_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	InputSetup.add_pad_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	InputSetup.add_pad_button("dodge", JOY_BUTTON_B)
	InputSetup.add_pad_button("attack", JOY_BUTTON_RIGHT_SHOULDER)
	InputSetup.add_pad_button("special", JOY_BUTTON_LEFT_SHOULDER)
	InputSetup.add_pad_button("skills", JOY_BUTTON_BACK)
	InputSetup.add_pad_button("use_potion", JOY_BUTTON_X)
	InputSetup.add_pad_button("inventory", JOY_BUTTON_Y)
	InputSetup.add_pad_button("interact", JOY_BUTTON_A)
	InputSetup.add_pad_button("pause", JOY_BUTTON_START)
	InputSetup.add_mouse_button("attack", MOUSE_BUTTON_LEFT)
	InputSetup.add_mouse_button("special", MOUSE_BUTTON_RIGHT)
	InputSetup.ensure_axis_action("aim_left", JOY_AXIS_RIGHT_X, -1.0)
	InputSetup.ensure_axis_action("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	InputSetup.ensure_axis_action("aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	InputSetup.ensure_axis_action("aim_down", JOY_AXIS_RIGHT_Y, 1.0)

# Da el foco a un control en el siguiente fotograma, solo si sigue en el árbol (evita errores
# si la escena se recarga justo antes).
static func focus_later(c: Control) -> void:
	var id := c.get_instance_id()   # se captura el identificador, no el objeto, por si se libera antes
	(func():
		var node := instance_from_id(id) as Control
		if node != null and node.is_inside_tree():
			node.grab_focus()).call_deferred()

static func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

# En modo táctil un toque genera también un clic de ratón "emulado". Para que mover el
# joystick no dispare el ataque, se quita el clic de ratón de las acciones de combate.
static func set_touch_mode(on: bool) -> void:
	if on == touch_mode:
		return
	touch_mode = on
	if on:
		aim_mode = "touch"
		_strip_mouse("attack")
		_strip_mouse("special")
	else:
		aim_mode = "keys"
		InputSetup.add_mouse_button("attack", MOUSE_BUTTON_LEFT)
		InputSetup.add_mouse_button("special", MOUSE_BUTTON_RIGHT)

static func _strip_mouse(action: String) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventMouseButton:
			InputMap.action_erase_event(action, e)

# Recuerda qué dispositivo se usó por última vez para decidir cómo se apunta.
static func track_device(event: InputEvent) -> void:
	if touch_mode:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			aim_mode = "mouse"
	elif event is InputEventKey:
		if event.pressed and not event.echo:
			aim_mode = "keys"
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > 0.5:
			aim_mode = "pad"
	elif event is InputEventJoypadButton:
		aim_mode = "pad"

# origin y mouse_world van en píxeles de diseño sobre el plano del suelo (ver W.xz).
static func aim_direction(origin: Vector2, mouse_world: Vector2, facing: Vector2, enemies: Array) -> Vector2:
	match aim_mode:
		"mouse":
			var d := mouse_world - origin
			if d.length() > 4.0:
				return d.normalized()
		"pad":
			var s := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
			if s.length() > 0.3:
				return s.normalized()
		"touch":
			var best: Node3D = null
			var best_d := TOUCH_AIM_RANGE
			for e in enemies:
				if is_instance_valid(e) and not e.is_queued_for_deletion():
					var dist := origin.distance_to(W.xz(e.global_position))
					if dist < best_d:
						best_d = dist
						best = e
			if best != null:
				return (W.xz(best.global_position) - origin).normalized()
	return facing
