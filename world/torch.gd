class_name Torch
extends StaticBody3D

# Brasero con llama animada y una luz 3D parpadeante que ilumina el suelo y los sprites cercanos.

var light: OmniLight3D
var flame: Sprite3D
var halo: Sprite3D
var base_energy := 1.6
var seed_t := 0.0

static func make(pos: Vector2) -> Torch:
	var t := Torch.new()
	t.position = W.to3(pos)
	return t

func _ready() -> void:
	seed_t = randf() * 10.0
	var made := Prop25D.make_sprite("res://assets/props/torch.png", 0.0, false)
	var stand: Sprite3D = made[0]
	stand.position = Vector3(0.0, 0.0, 6.0 * W.S)
	add_child(stand)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 8.0 * W.S
	cyl.height = 1.4
	shape.shape = cyl
	shape.position = Vector3(0, 0.7, 0)
	add_child(shape)
	flame = Sprite3D.new()
	var ftex := load("res://assets/fx/flame.png") as Texture2D
	flame.texture = ftex
	flame.pixel_size = 0.45 * W.S
	flame.offset = Vector2(0.0, ftex.get_height() / 2.0)
	flame.position = Vector3(0.0, 34.0 * W.S - 0.3, 0.0)
	flame.material_override = Fx.additive(ftex)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	halo = Sprite3D.new()
	var gt := load("res://assets/fx/glow.png") as Texture2D
	halo.texture = gt
	halo.pixel_size = 1.8 / 256.0
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.material_override = Fx.additive(gt, Color(1.0, 0.55, 0.2, 0.38))
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = flame.position + Vector3(0, 0.3, -0.05)
	add_child(halo)
	Fx.contact_shadow(self, 0.9, 0.5, 0.3)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.30)
	light.light_energy = base_energy
	light.omni_range = 6.5
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	light.position = Vector3(0.0, 1.3, 0.2)
	add_child(light)

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 + seed_t
	var f := 0.88 + 0.12 * sin(t * 9.0) + 0.06 * sin(t * 23.0 + 1.3)
	light.light_energy = base_energy * f
	flame.scale = Vector3(1.0, 0.92 + 0.1 * sin(t * 11.0), 1.0)
	halo.scale = Vector3.ONE * (0.92 + 0.12 * sin(t * 7.0) + 0.05 * sin(t * 19.0))
