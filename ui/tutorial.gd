class_name Tutorial
extends CanvasLayer
# Tutorial de bienvenida: te pide moverte, atacar y esquivar, y luego resume el resto de controles.
# Solo sale la primera vez (se guarda en settings.cfg). Para verlo otra vez, borra user://settings.cfg
# o pon GameSettings.tutorial_done = false. Se omite con el botón "Omitir" o con la tecla T.

var panel: PanelContainer
var title: Label
var body: Label
var step := 0
var timer := 0.0
var moved := 0.0
var done := false

func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_PAUSABLE   # no avanza mientras el menú principal está abierto
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.position.y = 88
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	title = Label.new()
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_font_size_override("font_size", 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	body = Label.new()
	body.add_theme_font_size_override("font_size", 16)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.custom_minimum_size = Vector2(520, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	var skip := Button.new()
	skip.text = "Omitir tutorial"
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(_finish)
	box.add_child(skip)
	_show_step()

func _touch() -> bool:
	return Controls.touch_mode or GameSettings.touch

func _show_step() -> void:
	var t := _touch()
	match step:
		0:
			title.text = "Bienvenida, aventurera"
			body.text = ("Mueve el joystick de la izquierda para caminar." if t
				else "Camina con W A S D o con el stick izquierdo del mando.")
		1:
			title.text = "Ataca"
			body.text = ("Pulsa el botón «Golpe» para atacar." if t
				else "Ataca con J, con clic izquierdo o con RB del mando. Apuntas hacia el enemigo más cercano.")
		2:
			title.text = "Esquiva"
			body.text = ("Pulsa «Esq.» para rodar: durante un instante eres invulnerable." if t
				else "Rueda con ESPACIO (o B en el mando): durante un instante eres invulnerable.\nCuando un enemigo se pone rojo y muestra «!», va a embestir: ¡esquiva o golpéalo para interrumpirlo!")
		3:
			title.text = "Todo lo demás"
			body.text = ("Hablar con los aldeanos, usar pociones, inventario y habilidades: botones de la derecha." if t
				else "E: hablar    Q: ataque giratorio    R: poción    I: inventario    K: habilidades\nEsc: pausa y guardar    Habla con la Capitana Brisa en el pueblo para tu primera misión.")
			timer = 9.0

func _process(delta: float) -> void:
	if done:
		return
	if Net.active or GameSettings.tutorial_done:
		_finish()
		return
	if Input.is_key_pressed(KEY_T):
		_finish()
		return
	match step:
		0:
			if Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.3:
				moved += delta
			if moved > 0.8:
				_next()
		1:
			if Input.is_action_just_pressed("attack"):
				_next()
		2:
			if Input.is_action_just_pressed("dodge"):
				_next()
		3:
			timer -= delta
			if timer <= 0.0:
				_finish()

func _next() -> void:
	step += 1
	Sfx.play("click", -8.0)
	_show_step()

func _finish() -> void:
	if done:
		return
	done = true
	GameSettings.tutorial_done = true
	GameSettings.save_settings()
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)
