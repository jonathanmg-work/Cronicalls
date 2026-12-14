class_name Npc
extends StaticBody3D

# Aldeano que da y recoge la misión. Se acerca y pulsa E (o el botón "Hablar").

@export var npc_name := "Aldeano"
@export var quest_id := "limpiar_bosque"
@export var sprite_path := "res://assets/sprites/villager.png"
@export var tint := Color.WHITE
@export var shop := false                 # si es true, tras hablar se abre la tienda
@export var stock: Array[String] = []     # ids de ItemData que vende

var near := false
var facing := Vector2.DOWN
var clock := 0.0
var dialogue: DialogueBox
var hint: Label3D

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 12.0 * W.S
	cyl.height = 1.2
	shape.shape = cyl
	shape.position = Vector3(0, 0.6, 0)
	add_child(shape)
	var sprite := SheetAnim.new()
	sprite.texture = load(sprite_path)
	sprite.modulate = tint
	sprite.hframes = 4
	sprite.vframes = 3
	add_child(sprite)
	hint = Label3D.new()
	hint.text = "E"
	hint.font_size = 64
	hint.pixel_size = 0.008
	hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint.no_depth_test = true
	hint.shaded = false
	hint.outline_size = 14
	hint.position = Vector3(0, 1.9, 0)
	hint.visible = false
	add_child(hint)
	var zone := Area3D.new()
	var zs := CollisionShape3D.new()
	var zc := SphereShape3D.new()
	zc.radius = 48.0 * W.S
	zs.shape = zc
	zs.position = Vector3(0, 0.6, 0)
	zone.add_child(zs)
	zone.body_entered.connect(func(b): if b.is_in_group("player"): _set_near(true))
	zone.body_exited.connect(func(b): if b.is_in_group("player"): _set_near(false))
	add_child(zone)
	dialogue = DialogueBox.new()
	add_child(dialogue)

func _process(delta: float) -> void:
	clock += delta
	if near:
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null:
			var d := p.global_position - global_position
			facing = Vector2(d.x, d.z).normalized()
		hint.position.y = 1.9 + sin(clock * 4.0) * 0.06
		hint.scale = Vector3.ONE * (1.0 + sin(clock * 4.0) * 0.06)

func _set_near(v: bool) -> void:
	near = v
	hint.visible = v

func _unhandled_input(event: InputEvent) -> void:
	if near and event.is_action_pressed("interact") and not Net.is_paused():
		_talk()

func _talk() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null:
		return
	var quests := p.get_node("Quests") as QuestLog
	var q: Dictionary = QuestData.QUESTS[quest_id]
	var d: Dictionary = q["dialogo"]
	var lines: Array[String] = []
	var req: String = q.get("requires", "")
	if req != "" and quests.state(req) != QuestLog.State.DONE and quests.state(quest_id) == QuestLog.State.NONE:
		lines.assign(d["locked"])
		dialogue.open(npc_name, lines)
		return
	match quests.state(quest_id):
		QuestLog.State.NONE:
			lines.assign(d["none"])
			dialogue.open(npc_name, lines)
			dialogue.finished.connect(func(): quests.start(quest_id), CONNECT_ONE_SHOT)
		QuestLog.State.ACTIVE:
			lines.assign(["Aún quedan enemigos (%d/%d). Ten cuidado ahí fuera." % [quests.get_progress(quest_id), q["count"]]])
			dialogue.open(npc_name, lines)
		QuestLog.State.READY:
			lines.assign(d["ready"])
			dialogue.open(npc_name, lines)
			dialogue.finished.connect(func():
				quests.turn_in(quest_id, p.get_node("Stats"), p.get_node("Inventory")), CONNECT_ONE_SHOT)
		_:
			lines.assign(d["done"])
			dialogue.open(npc_name, lines)
	if shop:
		dialogue.finished.connect(_open_shop.bind(p), CONNECT_ONE_SHOT)

func _open_shop(p: Node) -> void:
	var menu := ShopMenu.new()
	menu.inventory = p.get_node("Inventory")
	menu.stock = stock
	menu.vendor = npc_name
	get_parent().add_child(menu)
