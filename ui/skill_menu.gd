extends CanvasLayer

var stats: CharacterStats
var skills: SkillTree
var rows := {}
var points_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	await get_tree().process_frame
	var p := get_tree().get_first_node_in_group("player")
	stats = p.get_node("Stats")
	skills = p.get_node("Skills")
	_build()
	skills.changed.connect(_refresh)
	stats.leveled_up.connect(func(_l): _refresh())
	_refresh()

func _build() -> void:
	var panel := MenuStyle.wrap(self, 540.0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiTheme.banner("Habilidades", 0.8, 22))
	box.add_child(head)
	points_label = UiTheme.heading("", 17)
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(points_label)
	box.add_child(UiTheme.divider())
	for id in SkillData.ORDER:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.custom_minimum_size = Vector2(380, 0)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var button := Button.new()
		button.text = "Subir"
		button.pressed.connect(_on_learn.bind(id))
		row.add_child(label)
		row.add_child(button)
		box.add_child(row)
		rows[id] = {"label": label, "button": button}
	var close := Button.new()
	close.text = "Cerrar  (K)"
	close.pressed.connect(_toggle)
	box.add_child(close)

func _on_learn(id: String) -> void:
	skills.learn(id)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skills"):
		_toggle()

func _toggle() -> void:
	if not visible and Net.is_paused():
		return
	visible = not visible
	Net.set_paused(visible)
	if visible:
		_refresh()
		_focus_first()

func _focus_first() -> void:
	if Input.get_connected_joypads().is_empty():
		return
	for id in rows:
		var b: Button = rows[id]["button"]
		if not b.disabled:
			Controls.focus_later(b)
			return

func _refresh() -> void:
	points_label.text = "Puntos disponibles: %d" % stats.skill_points
	for id in rows:
		var d: Dictionary = SkillData.SKILLS[id]
		var r := skills.rank(id)
		var reason := skills.block_reason(id)
		var text := "%s  [%d/%d]\n%s" % [d["nombre"], r, d["max"], d["desc"]]
		if reason != "" and r < d["max"]:
			text += "\n» " + reason
		rows[id]["label"].text = text
		rows[id]["button"].disabled = reason != ""
