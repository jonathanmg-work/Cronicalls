class_name TouchControls
extends CanvasLayer

const STICK_RADIUS := 64.0
const DEADZONE := 0.2
const MOUSE_INDEX := 99   # el ratón actúa como un dedo más (para probar los controles en PC)

var canvas: Control
var shown := false
var screen_size := Vector2.ZERO
var stick_index := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
var buttons := {}            # nombre -> {pos, r, label, action}
var button_touches := {}     # índice del dedo -> nombre del botón
var pressed_buttons := {}    # nombre -> true mientras se mantiene
var was_paused := false

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_draw_ui)
	_layout()

func _wanted() -> bool:
	return Controls.is_mobile() or GameSettings.touch

func _process(_delta: float) -> void:
	var want := _wanted()
	if want != shown:
		shown = want
		Controls.set_touch_mode(want)
		if not want:
			_release_all()
	var paused := Net.is_paused()
	if paused and not was_paused:
		_release_all()   # se abrió un menú: soltar joystick y botones para que nada quede "atascado"
	was_paused = paused
	if get_viewport().get_visible_rect().size != screen_size:
		_layout()
	canvas.visible = shown and not paused

func _layout() -> void:
	screen_size = get_viewport().get_visible_rect().size
	var s := screen_size
	buttons = {
		"attack": {"pos": s - Vector2(120, 120), "r": 58.0, "label": "Golpe", "action": "attack"},
		"special": {"pos": s - Vector2(250, 78), "r": 38.0, "label": "Esp.", "action": "special"},
		"dodge": {"pos": s - Vector2(338, 132), "r": 38.0, "label": "Esq.", "action": "dodge"},
		"interact": {"pos": s - Vector2(212, 200), "r": 36.0, "label": "Hablar", "action": "interact"},
		"use_potion": {"pos": s - Vector2(80, 250), "r": 36.0, "label": "Poción", "action": "use_potion"},
		"inventory": {"pos": Vector2(s.x - 170, 44), "r": 26.0, "label": "Inv.", "action": "inventory"},
		"skills": {"pos": Vector2(s.x - 106, 44), "r": 26.0, "label": "Hab.", "action": "skills"},
		"pause": {"pos": Vector2(s.x - 42, 44), "r": 26.0, "label": "Pausa", "action": "pause"},
	}
	canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if not shown:
		return
	if event is InputEventScreenTouch:
		if not event.pressed:
			_touch_up(event.index)   # siempre se procesa, aunque haya un menú abierto
		elif not Net.is_paused():
			_touch_down(event.index, event.position)
	elif event is InputEventScreenDrag:
		if event.index == stick_index and not Net.is_paused():
			_stick_move(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Solo ratón real en PC: en un celular el toque ya llega como evento táctil.
		if event.device == InputEvent.DEVICE_ID_EMULATION or Controls.is_mobile():
			return
		if not event.pressed:
			_touch_up(MOUSE_INDEX)
		elif not Net.is_paused():
			_touch_down(MOUSE_INDEX, event.position)
	elif event is InputEventMouseMotion:
		if stick_index == MOUSE_INDEX and not Net.is_paused():
			_stick_move(event.position)

func _button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for n in buttons:
		var b: Dictionary = buttons[n]
		var d := pos.distance_to(b["pos"])
		if d <= float(b["r"]) * 1.2 and d < best_d:
			best_d = d
			best = n
	return best

func _touch_down(index: int, pos: Vector2) -> void:
	var btn := _button_at(pos)
	if btn != "":
		button_touches[index] = btn
		pressed_buttons[btn] = true
		_send(buttons[btn]["action"], true)
	elif stick_index == -1 and pos.x < screen_size.x * 0.5:
		stick_index = index
		stick_origin = pos
		stick_vec = Vector2.ZERO
	canvas.queue_redraw()

func _touch_up(index: int) -> void:
	if index == stick_index:
		stick_index = -1
		stick_vec = Vector2.ZERO
		_apply_stick()
	elif button_touches.has(index):
		var btn: String = button_touches[index]
		button_touches.erase(index)
		pressed_buttons.erase(btn)
		_send(buttons[btn]["action"], false)
	canvas.queue_redraw()

func _stick_move(pos: Vector2) -> void:
	var v := (pos - stick_origin) / STICK_RADIUS
	if v.length() > 1.0:
		v = v.normalized()
	stick_vec = v
	_apply_stick()
	canvas.queue_redraw()

func _apply_stick() -> void:
	var v := stick_vec
	var mag := v.length()
	if mag < DEADZONE:
		v = Vector2.ZERO
	else:
		v = v.normalized() * ((mag - DEADZONE) / (1.0 - DEADZONE))
	_axis("move_left", maxf(-v.x, 0.0))
	_axis("move_right", maxf(v.x, 0.0))
	_axis("move_up", maxf(-v.y, 0.0))
	_axis("move_down", maxf(v.y, 0.0))

func _axis(action: String, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)

func _release_all() -> void:
	for index in button_touches.keys():
		_send(buttons[button_touches[index]]["action"], false)
	button_touches.clear()
	pressed_buttons.clear()
	stick_index = -1
	stick_vec = Vector2.ZERO
	_apply_stick()
	canvas.queue_redraw()

func _draw_ui() -> void:
	if not shown:
		return
	var font := ThemeDB.fallback_font
	var base := stick_origin if stick_index != -1 else Vector2(140, screen_size.y - 140)
	canvas.draw_circle(base, STICK_RADIUS, Color(1, 1, 1, 0.08))
	canvas.draw_arc(base, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	var knob := base + stick_vec * STICK_RADIUS
	canvas.draw_circle(knob, 28.0, Color(1, 1, 1, 0.35 if stick_index != -1 else 0.18))
	for n in buttons:
		var b: Dictionary = buttons[n]
		var down: bool = pressed_buttons.has(n)
		var r: float = b["r"]
		canvas.draw_circle(b["pos"], r, Color(1, 1, 1, 0.4 if down else 0.14))
		canvas.draw_arc(b["pos"], r, 0.0, TAU, 40, Color(1, 1, 1, 0.55), 2.5)
		var fs := int(r * 0.42)
		canvas.draw_string(font, b["pos"] + Vector2(-r, fs * 0.35), b["label"],
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 1, 1, 0.9))
