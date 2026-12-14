class_name PauseMenu
extends CanvasLayer

var menu_box: VBoxContainer
var options: OptionsPanel
var resume_button: Button
var frame: Control

func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.05, 0.09, 0.65)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 10)
	panel.add_child(menu_box)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiTheme.banner("Pausa", 0.9, 26))
	menu_box.add_child(head)
	menu_box.add_child(UiTheme.divider())
	frame = panel
	resume_button = _button("Reanudar", close)
	_button("Guardar partida", _save)
	_button("Opciones", _on_options)
	_button("Menú principal", _to_menu)
	if not Controls.is_mobile() and not OS.has_feature("web"):
		_button("Salir del juego", func(): get_tree().quit())
	options = OptionsPanel.new()
	options.visible = false
	options.closed.connect(_show_main)
	center.add_child(options)

func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 48)
	b.pressed.connect(func():
		Sfx.play("click")
		callback.call())
	menu_box.add_child(b)
	return b

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if visible:
		if options.visible:
			_show_main()
		else:
			close()
	elif not Net.is_paused():   # con otro menú o un diálogo abierto, no se abre
		open()

func open() -> void:
	visible = true
	Net.set_paused(true)
	_show_main()

func close() -> void:
	visible = false
	Net.set_paused(false)

func _show_main() -> void:
	options.visible = false
	frame.visible = true
	menu_box.visible = true
	Controls.focus_later(resume_button)

func _on_options() -> void:
	frame.visible = false
	menu_box.visible = false
	options.visible = true
	options.focus_first()

func _save() -> void:
	var sm := get_tree().get_first_node_in_group("save_manager") as SaveManager
	if sm:
		sm.save()

func _to_menu() -> void:
	_save()
	Net.leave()
	GameState.menu_shown = false
	Net.set_paused(false)
	get_tree().reload_current_scene()
