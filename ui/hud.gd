class_name Hud
extends CanvasLayer

# Interfaz: insignia de nivel, barra de vida con corazón, barra de experiencia y pociones.

var health: Health
var stats: CharacterStats
var inventory: Inventory
var hp_bar: ProgressBar
var hp_text: Label
var xp_back: ColorRect
var xp_fill: ColorRect
var level_label: Label
var potion_label: Label
var gold_label: Label
var alert: Label

func _bar_style(color: Color, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	return s

func _outlined(l: Label, size: int, outline: int = 5) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", outline)

func _icon(path: String, pos: Vector2, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture = load(path)
	t.custom_minimum_size = size
	t.position = pos
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _frame(pos: Vector2, size: Vector2) -> Panel:
	var f := Panel.new()
	f.position = pos
	f.size = size
	f.add_theme_stylebox_override("panel", UiTheme.tex_style("res://assets/ui/barframe.png", 12))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Barra de vida con marco dorado
	root.add_child(_frame(Vector2(70, 12), Vector2(262, 32)))
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(76, 17)
	hp_bar.size = Vector2(250, 22)
	hp_bar.custom_minimum_size = Vector2(250, 22)
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.92, 0.22, 0.32), 5))
	hp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.16, 0.05, 0.1, 0.9), 5))
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_bar)
	hp_text = Label.new()
	hp_text.position = Vector2(76, 18)
	hp_text.size = Vector2(250, 22)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outlined(hp_text, 15, 5)
	root.add_child(hp_text)

	# Barra de experiencia
	root.add_child(_frame(Vector2(78, 48), Vector2(214, 16)))
	xp_back = ColorRect.new()
	xp_back.position = Vector2(83, 52)
	xp_back.size = Vector2(204, 8)
	xp_back.color = Color(0.04, 0.1, 0.2, 0.95)
	xp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(xp_back)
	xp_fill = ColorRect.new()
	xp_fill.size = Vector2(0, 8)
	xp_fill.color = Color(0.35, 0.85, 1.0)
	xp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_back.add_child(xp_fill)

	# Medallón de nivel (encima de las barras)
	root.add_child(_icon("res://assets/ui/medal.png", Vector2(2, 0), Vector2(84, 84)))
	level_label = Label.new()
	level_label.position = Vector2(2, 24)
	level_label.size = Vector2(84, 36)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_label.add_theme_font_override("font", UiTheme.title_font())
	_outlined(level_label, 26, 7)
	root.add_child(level_label)
	root.add_child(_icon("res://assets/ui/heart.png", Vector2(62, 6), Vector2(26, 26)))

	# Poción en su medallón
	root.add_child(_icon("res://assets/ui/medal.png", Vector2(86, 66), Vector2(44, 44)))
	root.add_child(_icon("res://assets/sprites/items/pocion_vida.png", Vector2(95, 75), Vector2(26, 26)))
	potion_label = Label.new()
	potion_label.position = Vector2(136, 78)
	_outlined(potion_label, 16, 5)
	root.add_child(potion_label)
	gold_label = Label.new()
	gold_label.position = Vector2(212, 78)
	gold_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_outlined(gold_label, 16, 5)
	root.add_child(gold_label)

	alert = Label.new()
	alert.position = Vector2(84, 114)
	alert.add_theme_font_override("font", UiTheme.title_font())
	alert.add_theme_color_override("font_color", UiTheme.GOLD)
	_outlined(alert, 14, 5)
	root.add_child(alert)

	# Furia (debajo de la barra de experiencia) y contador de golpes seguidos
	rage_back = ColorRect.new()
	rage_back.color = Color(0.1, 0.05, 0.08, 0.8)
	rage_back.position = Vector2(78, 58)
	rage_back.size = Vector2(150, 6)
	root.add_child(rage_back)
	rage_fill = ColorRect.new()
	rage_fill.color = Color(0.95, 0.35, 0.25)
	rage_fill.size = Vector2(0, 6)
	rage_back.add_child(rage_fill)
	chain_label = Label.new()
	chain_label.position = Vector2(84, 134)
	chain_label.add_theme_font_override("font", UiTheme.title_font())
	_outlined(chain_label, 20, 6)
	root.add_child(chain_label)

	await get_tree().process_frame
	var p := get_tree().get_first_node_in_group("player")
	if p == null:
		return
	if p.has_signal("combat_changed"):
		p.combat_changed.connect(_on_combat)
	health = p.get_node("Health")
	stats = p.get_node("Stats")
	inventory = p.get_node("Inventory")
	health.changed.connect(func(_c, _m): _refresh())
	stats.xp_changed.connect(func(_x, _n): _refresh())
	stats.leveled_up.connect(func(_l): _refresh())
	inventory.changed.connect(_refresh)
	_refresh()

var rage_back: ColorRect
var rage_fill: ColorRect
var chain_label: Label

func _on_combat(rage: float, chain: int, rage_on: bool) -> void:
	rage_fill.size.x = rage_back.size.x * clampf(rage / 100.0, 0.0, 1.0)
	rage_fill.color = Color(1.0, 0.85, 0.3) if rage_on else Color(0.95, 0.35, 0.25)
	if chain >= 2:
		chain_label.text = "x%d golpes%s" % [chain, "  ¡FURIA!" if rage_on else ""]
		chain_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.3) if chain < 8 else Color(1.0, 0.85, 0.3))
	else:
		chain_label.text = "¡FURIA!" if rage_on else ""
		chain_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.3))

func _refresh() -> void:
	hp_bar.max_value = health.max_health
	hp_bar.value = health.current
	hp_text.text = "%d / %d" % [health.current, health.max_health]
	xp_fill.size.x = xp_back.size.x * clampf(float(stats.xp) / float(maxi(stats.xp_to_next(), 1)), 0.0, 1.0)
	level_label.text = str(stats.level)
	potion_label.text = "x%d  [R]" % inventory.count("pocion_vida")
	gold_label.text = "Oro %d" % inventory.gold
	alert.text = "¡%d punto(s) de habilidad! [K]" % stats.skill_points if stats.skill_points > 0 else ""
