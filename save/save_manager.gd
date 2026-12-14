class_name SaveManager
extends Node

var player: Node
var timer: Timer
var toast: Label

func _ready() -> void:
	player = get_parent()
	add_to_group("save_manager")
	InputSetup.ensure_action("save_game", KEY_F6)
	InputSetup.ensure_action("load_game", KEY_F7)
	InputSetup.ensure_action("delete_save", KEY_F9)
	_build_toast()
	timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = 1.5
	timer.timeout.connect(func(): save("Autoguardado"))
	add_child(timer)
	# Esperar un fotograma para que el resto de nodos del nivel ya existan.
	await get_tree().process_frame
	var data := SaveSystem.read()
	if data.is_empty():
		SaveSystem.defeated.clear()
	else:
		SaveSystem.apply(player, data)
		show_toast("Partida cargada")
	# El autoguardado se conecta después de cargar, para no guardar al cargar.
	(player.get_node("Stats") as CharacterStats).leveled_up.connect(func(_l): _queue_save())
	(player.get_node("Skills") as SkillTree).changed.connect(_queue_save)
	(player.get_node("Inventory") as Inventory).changed.connect(_queue_save)
	(player.get_node("Quests") as QuestLog).changed.connect(_queue_save)

func _queue_save() -> void:
	if timer.is_stopped():
		timer.start()

func save(message: String = "Partida guardada") -> void:
	if SaveSystem.write(SaveSystem.collect(player)):
		show_toast(message)
	else:
		show_toast("No se pudo guardar")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		save()
	elif event.is_action_pressed("load_game"):
		get_tree().reload_current_scene()  # al arrancar, la escena carga el último guardado
	elif event.is_action_pressed("delete_save"):
		SaveSystem.delete()
		SaveSystem.defeated.clear()
		get_tree().reload_current_scene()

func _build_toast() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	toast = Label.new()
	toast.anchor_left = 1.0
	toast.anchor_right = 1.0
	toast.offset_left = -260.0
	toast.offset_right = -8.0
	toast.offset_top = 8.0
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast.modulate.a = 0.0
	layer.add_child(toast)

func show_toast(text: String) -> void:
	toast.text = text
	toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)
