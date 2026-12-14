class_name ShopMenu
extends CanvasLayer
# Tienda del Mercader: compra objetos con oro. Se cierra con Esc / botón de cancelar / "Cerrar".

var inventory: Inventory
var stock: Array[String] = []
var vendor := "Mercader"
var box: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Net.set_paused(true)
	var panel := MenuStyle.wrap(self, 560.0)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	inventory.changed.connect(_refresh)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	if inventory.changed.is_connected(_refresh):
		inventory.changed.disconnect(_refresh)
	Net.set_paused(false)
	queue_free()

func _refresh() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiTheme.banner(vendor, 0.8, 22))
	box.add_child(head)
	var gold := Label.new()
	gold.text = "Tu oro: %d" % inventory.gold
	gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	box.add_child(gold)
	box.add_child(UiTheme.divider())
	var first: Button = null
	for id in stock:
		var data: Dictionary = ItemData.ITEMS[id]
		var price: int = ItemData.PRICES.get(id, 10)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(34, 34)
		icon.texture = load("res://assets/sprites/items/%s.png" % id)
		row.add_child(icon)
		var info := Label.new()
		info.text = "%s  (%s)\nTienes: %d" % [data["nombre"], ItemData.describe(id), inventory.count(id)]
		info.custom_minimum_size = Vector2(330, 0)
		row.add_child(info)
		var b := Button.new()
		b.text = "Comprar  %d" % price
		b.disabled = inventory.gold < price
		b.pressed.connect(_buy.bind(id, price))
		row.add_child(b)
		box.add_child(row)
		if first == null and not b.disabled:
			first = b
	box.add_child(UiTheme.divider())
	var close := Button.new()
	close.text = "Cerrar"
	close.pressed.connect(_close)
	box.add_child(close)
	Controls.focus_later(first if first != null else close)

func _buy(id: String, price: int) -> void:
	if inventory.spend_gold(price):
		inventory.add_item(id)
		Sfx.play("quest", -6.0)
