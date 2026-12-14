extends SceneTree
# Genera res://ui/arcane_theme.tres a partir de UiTheme.build().
# Uso:  godot --headless --path . -s tools/make_theme.gd
func _initialize() -> void:
	var err := ResourceSaver.save(UiTheme.build(), "res://ui/arcane_theme.tres")
	print("tema guardado: ", err == OK)
	quit()
