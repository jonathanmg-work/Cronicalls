class_name DialogueBox
extends CanvasLayer

signal finished

var lines: Array[String] = []
var index := 0
var opened_frame := -1
var name_label: Label
var text_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = -176
	panel.offset_bottom = -16
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	name_label = Label.new()
	name_label.add_theme_font_override("font", UiTheme.title_font())
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", UiTheme.GOLD)
	box.add_child(name_label)
	box.add_child(UiTheme.divider())
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_label.custom_minimum_size = Vector2(0, 60)
	box.add_child(text_label)
	var hint := Label.new()
	hint.text = "[E / clic / botón A / toque] continuar"
	hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(hint)

func open(speaker: String, new_lines: Array[String]) -> void:
	name_label.text = speaker
	lines = new_lines
	index = 0
	text_label.text = lines[0]
	opened_frame = Engine.get_process_frames()
	visible = true
	Net.set_paused(true)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	var tapped: bool = event is InputEventScreenTouch and event.pressed
	if event.is_action_pressed("interact") or event.is_action_pressed("attack") or tapped:
		get_viewport().set_input_as_handled()
		Sfx.play("click", -8.0)
		index += 1
		if index >= lines.size():
			visible = false
			Net.set_paused(false)
			finished.emit()
		else:
			text_label.text = lines[index]
