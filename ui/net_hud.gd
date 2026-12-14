class_name NetHud
extends CanvasLayer
# Lista de jugadores conectados (arriba a la derecha) + datos de la sala si eres el anfitrión.

var label: Label

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.position = Vector2(-12, 70)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 14)
	panel.add_child(label)
	Net.roster_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if not Net.active:
		queue_free()
		return
	var t := "EN LÍNEA\n"
	if Net.is_host:
		var ips := Net.local_ips()
		t += "Sala: %s : %d\n" % [(ips[0] if ips.size() > 0 else "?"), Net.PORT]
	for id in Net.order:
		t += "● %s%s\n" % [Net.display_name(id), " (tú)" if id == Net.my_id() else ""]
	label.text = t.strip_edges()
