class_name UiTheme

# Tema "Arcano": paneles azul verdoso con marco dorado, botones con borde dorado, títulos con fuente de serif.
# Se aplica una sola vez a la ventana raíz (UiTheme.apply) y todos los menús lo heredan.
# El arte sale de tools/art/art_ui.py (assets/ui/).

const GOLD := Color(1.0, 0.86, 0.45)
const GOLD_D := Color(0.72, 0.5, 0.15)
const CREAM := Color(0.96, 0.93, 0.83)
const OUTLINE := Color(0.06, 0.04, 0.02)

static var _theme: Theme
static var _title_font: FontFile

static func title_font() -> FontFile:
	if _title_font == null:
		_title_font = load("res://assets/fonts/title.ttf")
	return _title_font

static func apply(tree: SceneTree) -> void:
	tree.root.theme = build()

static func tex_style(path: String, margin: int, content: Vector4 = Vector4(14, 8, 14, 8)) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(path)
	s.set_texture_margin_all(margin)
	s.content_margin_left = content.x
	s.content_margin_top = content.y
	s.content_margin_right = content.z
	s.content_margin_bottom = content.w
	return s

static func panel_style() -> StyleBoxTexture:
	var s := tex_style("res://assets/ui/panel.png", 34, Vector4(28, 26, 28, 26))
	return s

static func flat(color: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	return s

static func build() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 16

	# Etiquetas
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)

	# Paneles
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())

	# Botones
	var normal := tex_style("res://assets/ui/button_normal.png", 18)
	var hover := tex_style("res://assets/ui/button_hover.png", 18)
	var pressed := tex_style("res://assets/ui/button_pressed.png", 18)
	var disabled := tex_style("res://assets/ui/button_disabled.png", 18)
	var focus := tex_style("res://assets/ui/button_hover.png", 18)
	focus.modulate_color = Color(1.15, 1.1, 0.8)
	for type in ["Button", "CheckButton", "OptionButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, Color(1, 1, 1))
		t.set_color("font_hover_color", type, Color(1, 1, 0.85))
		t.set_color("font_pressed_color", type, Color(0.85, 0.95, 1))
		t.set_color("font_focus_color", type, Color(1, 1, 0.85))
		t.set_color("font_disabled_color", type, Color(0.7, 0.72, 0.72))
		t.set_color("font_outline_color", type, Color(0.02, 0.2, 0.3))
		t.set_constant("outline_size", type, 4)
	t.set_font_size("font_size", "Button", 18)

	# Deslizador
	t.set_stylebox("slider", "HSlider", flat(Color(0.03, 0.1, 0.15), GOLD_D, 2, 6))
	t.set_stylebox("grabber_area", "HSlider", flat(Color(0.2, 0.7, 0.85), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(Color(0.35, 0.85, 0.95), Color(0, 0, 0, 0), 0, 6))
	var img: Image = load("res://assets/ui/medal.png").get_image()
	img.resize(30, 30, Image.INTERPOLATE_LANCZOS)
	var grab := ImageTexture.create_from_image(img)
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", grab)
	t.set_icon("grabber_disabled", "HSlider", grab)
	t.set_constant("center_grabber", "HSlider", 0)

	_theme = t
	return t

# Título con la cresta dorada. scale = tamaño de la cresta; size = tamaño del texto.
static func banner(text: String, scale: float = 1.0, size: int = 24) -> Control:
	var tex := load("res://assets/ui/banner.png") as Texture2D
	var c := Control.new()
	c.custom_minimum_size = tex.get_size() * scale
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := TextureRect.new()
	r.texture = tex
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(r)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 26.0 * scale)
	l.size = Vector2(tex.get_width() * scale, 52.0 * scale)
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.2, 0.3))
	l.add_theme_constant_override("outline_size", 7)
	c.add_child(l)
	return c

static func divider() -> TextureRect:
	var d := TextureRect.new()
	d.texture = load("res://assets/ui/divider.png")
	d.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	d.custom_minimum_size = Vector2(0, 22)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d

# Etiqueta de sección dorada con fuente de título.
static func heading(text: String, size: int = 18) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	return l
