class_name Pickup
extends Area3D

var item_id := ""

# pos en metros (global_position de quien lo suelta).
static func spawn(parent: Node, pos: Vector3, id: String) -> void:
	var p := Pickup.new()
	p.item_id = id
	p.position = Vector3(pos.x, 0.0, pos.z)
	parent.add_child.call_deferred(p)

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 14.0 * W.S
	shape.shape = sph
	shape.position = Vector3(0, 0.4, 0)
	add_child(shape)
	var sprite := Sprite3D.new()
	var icon_path := "res://assets/sprites/items/%s.png" % item_id
	if ResourceLoader.exists(icon_path):
		sprite.texture = load(icon_path)
		sprite.pixel_size = 0.42 * W.S
	else:
		sprite.texture = load("res://icon.svg")
		sprite.pixel_size = 0.12 * W.S
		sprite.modulate = ItemData.ITEMS[item_id].get("color", Color.WHITE)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = Vector3(0, 0.55, 0)
	add_child(sprite)
	var tw := create_tween().set_loops()
	tw.tween_property(sprite, "position:y", 0.55 + 4.0 * W.S, 0.5)
	tw.tween_property(sprite, "position:y", 0.55, 0.5)
	var glow := Sprite3D.new()
	var gt := load("res://assets/fx/glow.png") as Texture2D
	glow.texture = gt
	glow.pixel_size = 1.1 / 256.0
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.material_override = Fx.additive(gt, Color(1.0, 0.85, 0.45, 0.55))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position = Vector3(0, 0.5, -0.05)
	add_child(glow)
	var gw := create_tween().set_loops()
	gw.tween_property(glow, "scale", Vector3.ONE * 1.25, 0.7).set_trans(Tween.TRANS_SINE)
	gw.tween_property(glow, "scale", Vector3.ONE * 0.85, 0.7).set_trans(Tween.TRANS_SINE)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	var inv := body.get_node_or_null("Inventory") as Inventory
	if inv:
		inv.add_item(item_id)
		Sfx.play("pickup")
		Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(1.0, 0.9, 0.5), 8)
		queue_free()
