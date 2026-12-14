class_name InventoryMenu
extends CanvasLayer

var inventory: Inventory
var box: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	InputSetup.ensure_action("inventory", KEY_I, JOY_BUTTON_Y)
	inventory = get_parent().get_node("Inventory")
	inventory.changed.connect(_refresh)
	var panel := MenuStyle.wrap(self, 540.0)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		_toggle()

func _toggle() -> void:
	if not visible and Net.is_paused():
		return
	visible = not visible
	Net.set_paused(visible)
	if visible:
		_refresh()

func _centered(c: Control) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	return h

func _label(text: String, width: int = 400) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(width, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _row(text: String, button_text: String, callback: Callable, enabled: bool = true) -> void:
	var row := HBoxContainer.new()
	row.add_child(_label(text))
	var b := Button.new()
	b.text = button_text
	b.disabled = not enabled
	b.pressed.connect(callback)
	row.add_child(b)
	box.add_child(row)

func _refresh() -> void:
	if box == null:
		return
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_child(_centered(UiTheme.banner("Inventario", 0.8, 22)))
	box.add_child(UiTheme.heading("Equipo"))
	for slot in ItemData.SLOTS:
		var name_txt: String = ItemData.SLOT_NAMES[slot]
		if inventory.equipped.has(slot):
			var id: String = inventory.equipped[slot]
			_row("%s: %s (%s)" % [name_txt, ItemData.ITEMS[id]["nombre"], ItemData.describe(id)],
				"Quitar", inventory.unequip.bind(slot))
		else:
			_row("%s: (vacío)" % name_txt, "Quitar", inventory.unequip.bind(slot), false)
	box.add_child(UiTheme.divider())
	box.add_child(UiTheme.heading("Mochila"))
	if inventory.items.is_empty():
		box.add_child(_label("(vacía)"))
	for id in inventory.items:
		var d: Dictionary = ItemData.ITEMS[id]
		var text := "%s x%d — %s" % [d["nombre"], inventory.items[id], ItemData.describe(id)]
		if d.has("slot"):
			_row(text, "Equipar", inventory.equip.bind(id))
		else:
			_row(text, "Usar", inventory.use.bind(id))
	var close := Button.new()
	close.text = "Cerrar  (I)"
	close.pressed.connect(_toggle)
	box.add_child(close)
	if visible:
		_focus_first()

func _find_button(node: Node) -> Button:
	for c in node.get_children():
		if c is Button and not c.disabled and not c.is_queued_for_deletion():
			return c
		var inner := _find_button(c)
		if inner != null:
			return inner
	return null

func _focus_first() -> void:
	if Input.get_connected_joypads().is_empty():
		return
	var b := _find_button(box)
	if b != null:
		Controls.focus_later(b)
