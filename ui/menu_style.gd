class_name MenuStyle

# Aspecto común de los paneles (opciones, habilidades, inventario): usa el tema "Arcano" (ui_theme.gd).

static func panel_style() -> StyleBoxTexture:
	return UiTheme.panel_style()

# Atenúa el juego, centra un panel con fondo propio y lo devuelve para rellenarlo.
static func wrap(layer_node: CanvasLayer, min_width: float) -> PanelContainer:
	layer_node.layer = 30
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.05, 0.09, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer_node.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer_node.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 0)
	center.add_child(panel)
	return panel
