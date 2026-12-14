class_name GameSettings

const PATH := "user://settings.cfg"
const BASE_SIZE := Vector2i(1152, 648)

static var volume := 0.8
static var fullscreen := false
static var effects := true   # post-proceso, luces y partículas
static var tutorial_done := false
static var touch := false   # forzar los controles táctiles (útil para probar en PC)

static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		volume = clampf(float(cfg.get_value("game", "volume", volume)), 0.0, 1.0)
		fullscreen = bool(cfg.get_value("game", "fullscreen", fullscreen))
		touch = bool(cfg.get_value("game", "touch", touch))
		effects = bool(cfg.get_value("game", "effects", effects))
		tutorial_done = bool(cfg.get_value("game", "tutorial_done", tutorial_done))
	apply()
	apply_window()

static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "volume", volume)
	cfg.set_value("game", "fullscreen", fullscreen)
	cfg.set_value("game", "touch", touch)
	cfg.set_value("game", "effects", effects)
	cfg.set_value("game", "tutorial_done", tutorial_done)
	cfg.save(PATH)

static func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	# Solo se cambia el modo si hace falta: así no se desmaximiza la ventana al recargar la escena.
	var mode := DisplayServer.window_get_mode()
	var is_fullscreen := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

# Escala la interfaz con la ventana (sirve igual en PC y en celular) sin tocar project.godot.
static func apply_window() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var win := tree.root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = BASE_SIZE
	if Controls.is_mobile():
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
