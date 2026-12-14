class_name MainMenu
extends CanvasLayer

const TITLE := "Crónicas de Albor"   # cambia aquí el nombre del juego

const HELP := "Mover: WASD / stick izquierdo / joystick táctil\n" \
	+ "Atacar: clic izquierdo o J / RB (apunta con el ratón o el stick derecho)\n" \
	+ "Especial: clic derecho o Q   ·   Poción: R   ·   Hablar: E\n" \
	+ "Inventario: I   ·   Habilidades: K   ·   Pausa: Esc"

var menu_box: VBoxContainer
var frame: Control
var column: VBoxContainer
var options: OptionsPanel
var continue_button: Button
var new_button: Button
var has_save := false
var confirming := false

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	Net.set_paused(true)
	has_save = SaveSystem.has_save()

	# Fondo: patrón azul verdoso, llamas azules a los lados y estrellas que titilan.
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/pattern.png")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(1, 1, 1, 0.97)
	add_child(bg)
	var vignette := ColorRect.new()
	vignette.color = Color(0, 0.02, 0.05, 0.35)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)
	_flames(false)
	_flames(true)
	_stars()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", -8)
	center.add_child(column)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiTheme.banner(TITLE, 1.55, 28))
	column.add_child(head)
	frame = PanelContainer.new()
	column.add_child(frame)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 10)
	frame.add_child(menu_box)

	continue_button = _button("Continuar", _on_continue)
	new_button = _button("Nueva partida" if has_save else "Jugar", _on_new)
	_button("Multijugador", _on_multi)
	_button("Opciones", _on_options)
	if not Controls.is_mobile() and not OS.has_feature("web"):
		_button("Salir", func(): get_tree().quit())
	continue_button.visible = has_save

	var help := Label.new()
	help.text = HELP
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.modulate = Color(1, 1, 1, 0.75)
	help.add_theme_font_size_override("font_size", 13)
	menu_box.add_child(UiTheme.divider())
	menu_box.add_child(help)

	_build_multi()
	options = OptionsPanel.new()
	options.visible = false
	options.closed.connect(_show_main)
	column.add_sibling(options)
	_focus_main()

func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 50)
	b.pressed.connect(func():
		Sfx.play("click")
		callback.call())
	menu_box.add_child(b)
	return b

func _focus_main() -> void:
	Controls.focus_later(continue_button if has_save else new_button)

func _show_main() -> void:
	options.visible = false
	multi.visible = false
	frame.visible = true
	menu_box.visible = true
	column_show(true)
	_focus_main()

func _on_options() -> void:
	frame.visible = false
	column_show(false)
	options.visible = true
	options.focus_first()

# ---------------------------------------------------------------- multijugador
var multi: PanelContainer
var ip_edit: LineEdit
var multi_status: Label

func _build_multi() -> void:
	multi = PanelContainer.new()
	multi.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	multi.add_child(box)
	box.add_child(UiTheme.heading("Multijugador cooperativo"))
	var info := Label.new()
	info.text = "Hasta 4 jugadores. Cada uno conserva su personaje y su inventario.\nPuerto UDP %d. Por Internet: reenvía el puerto o usa Radmin/ZeroTier/Hamachi." % Net.PORT
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 13)
	box.add_child(info)
	var host_b := _mbutton(box, "Crear sala (ser anfitrión)", _on_host)
	box.add_child(UiTheme.divider())
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "IP del anfitrión (ej. 192.168.1.20)"
	ip_edit.custom_minimum_size = Vector2(320, 44)
	box.add_child(ip_edit)
	_mbutton(box, "Unirse a la sala", _on_join)
	multi_status = Label.new()
	multi_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	multi_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	multi_status.custom_minimum_size = Vector2(320, 0)
	box.add_child(multi_status)
	_mbutton(box, "Volver", _show_main)
	column.add_sibling(multi)
	multi.set_meta("first", host_b)

func _mbutton(parent: Node, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 50)
	b.pressed.connect(func():
		Sfx.play("click")
		callback.call())
	parent.add_child(b)
	return b

func _on_multi() -> void:
	frame.visible = false
	column_show(false)
	multi.visible = true
	multi_status.text = ""
	Controls.focus_later(multi.get_meta("first"))

func _on_host() -> void:
	var err := Net.host()
	if err != OK:
		multi_status.text = "No se pudo crear la sala (¿puerto %d ocupado?)." % Net.PORT
		return
	Net.world = get_parent()
	get_parent().add_child(NetHud.new())
	_on_continue()

func _on_join() -> void:
	var ip := ip_edit.text.strip_edges()
	if ip == "":
		multi_status.text = "Escribe la IP del anfitrión."
		return
	var err := Net.join(ip)
	if err != OK:
		multi_status.text = "IP no válida."
		return
	multi_status.text = "Conectando..."
	Net.joined_ok.connect(_joined, CONNECT_ONE_SHOT)
	Net.join_failed.connect(_join_failed, CONNECT_ONE_SHOT)

func _joined() -> void:
	if Net.join_failed.is_connected(_join_failed):
		Net.join_failed.disconnect(_join_failed)
	Net.register_world(get_parent())
	get_parent().add_child(NetHud.new())
	_on_continue()

func _join_failed() -> void:
	if Net.joined_ok.is_connected(_joined):
		Net.joined_ok.disconnect(_joined)
	Net.leave()
	multi_status.text = "No se pudo conectar. Revisa la IP, el puerto y el cortafuegos."

func _on_continue() -> void:
	Net.set_paused(false)
	queue_free()

func _on_new() -> void:
	if has_save and not confirming:
		confirming = true
		new_button.text = "¿Seguro? Se borrará tu partida"
		return
	SaveSystem.delete()
	SaveSystem.defeated.clear()
	GameState.menu_shown = true
	Net.set_paused(false)
	get_tree().reload_current_scene()

func column_show(on: bool) -> void:
	column.visible = on   # oculta/enseña título + panel

func _flames(right: bool) -> void:
	var f := TextureRect.new()
	f.texture = load("res://assets/ui/flames.png")
	f.flip_h = right
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_SCALE
	f.anchor_top = 0.0
	f.anchor_bottom = 1.0
	f.anchor_left = 1.0 if right else 0.0
	f.anchor_right = 1.0 if right else 0.0
	f.offset_left = -190.0 if right else 0.0
	f.offset_right = 0.0 if right else 190.0
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var tw := f.create_tween().set_loops()
	tw.tween_property(f, "modulate", Color(1.2, 1.25, 1.3, 1.0), 1.1 + (0.3 if right else 0.0)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(f, "modulate", Color(0.85, 0.9, 1.0, 0.9), 1.1 + (0.3 if right else 0.0)).set_trans(Tween.TRANS_SINE)

func _stars() -> void:
	var tex := load("res://assets/ui/star.png") as Texture2D
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 16:
		var s := TextureRect.new()
		s.texture = tex
		s.position = Vector2(rng.randf_range(0.12, 0.88) * 1152.0, rng.randf_range(0.04, 0.96) * 648.0)
		s.scale = Vector2.ONE * rng.randf_range(0.35, 0.8)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", 0.15, rng.randf_range(0.8, 1.8))
		tw.tween_property(s, "modulate:a", 1.0, rng.randf_range(0.8, 1.8))
