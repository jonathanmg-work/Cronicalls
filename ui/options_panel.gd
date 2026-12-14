class_name OptionsPanel
extends PanelContainer

signal closed

var volume_slider: HSlider
var volume_label: Label
var fullscreen_check: Button   # botones de activar/desactivar: más visibles y fáciles de tocar
var touch_check: Button
var effects_check: Button
var back_button: Button

func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiTheme.banner("Opciones", 0.8, 22))
	box.add_child(head)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label := Label.new()
	name_label.text = "Volumen"
	name_label.custom_minimum_size = Vector2(110, 0)
	row.add_child(name_label)
	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = GameSettings.volume
	volume_slider.custom_minimum_size = Vector2(240, 34)
	volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume_slider.value_changed.connect(_on_volume)
	volume_slider.drag_ended.connect(func(_changed): Sfx.play("click"))
	row.add_child(volume_slider)
	volume_label = Label.new()
	volume_label.custom_minimum_size = Vector2(50, 0)
	row.add_child(volume_label)
	box.add_child(row)

	fullscreen_check = _toggle("Pantalla completa", GameSettings.fullscreen, _on_fullscreen)
	box.add_child(fullscreen_check)
	effects_check = _toggle("Efectos visuales (luces, post-proceso)", GameSettings.effects, _on_effects)
	box.add_child(effects_check)
	touch_check = _toggle("Controles táctiles en pantalla", GameSettings.touch, _on_touch)
	box.add_child(touch_check)

	back_button = Button.new()
	back_button.text = "Volver"
	back_button.custom_minimum_size = Vector2(0, 46)
	back_button.pressed.connect(func():
		Sfx.play("click")
		closed.emit())
	box.add_child(back_button)
	_update_label()

func _toggle(label: String, value: bool, callback: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 46)
	b.set_meta("label", label)
	b.button_pressed = value
	_refresh_toggle(b)
	b.toggled.connect(func(on: bool):
		_refresh_toggle(b)
		callback.call(on))
	return b

func _refresh_toggle(b: Button) -> void:
	b.text = "%s:  %s" % [b.get_meta("label"), "SÍ" if b.button_pressed else "no"]
	b.modulate = Color(0.6, 1.0, 0.65) if b.button_pressed else Color.WHITE

func focus_first() -> void:
	Controls.focus_later(volume_slider)

func _update_label() -> void:
	volume_label.text = "%d%%" % roundi(GameSettings.volume * 100.0)

func _on_volume(value: float) -> void:
	GameSettings.volume = value
	GameSettings.apply()
	GameSettings.save_settings()
	_update_label()

func _on_fullscreen(on: bool) -> void:
	GameSettings.fullscreen = on
	GameSettings.apply()
	GameSettings.save_settings()

func _on_effects(on: bool) -> void:
	GameSettings.effects = on
	GameSettings.save_settings()

func _on_touch(on: bool) -> void:
	GameSettings.touch = on
	GameSettings.save_settings()
