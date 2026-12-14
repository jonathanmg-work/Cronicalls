class_name Prop25D
extends StaticBody3D

# Objeto del mundo: una tarjeta 2D vertical que mira a la cámara, con viento y colisión en el suelo.
# La copa se vuelve translúcida cuando el jugador queda detrás.

static var _shader: Shader
static var _shared := {}

var sprite: Sprite3D
var mat: ShaderMaterial
var fade_height := 0.0
var half_width := 36.0
var player: Node3D
var alpha := 1.0

static func _material(strength: float, unique: bool) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/sprite_prop.gdshader")
	var key := snappedf(strength, 0.1)
	if not unique and _shared.has(key):
		return _shared[key]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("sway", strength * W.S)
	m.set_shader_parameter("stretch", W.STRETCH)
	if not unique:
		_shared[key] = m
	return m

# Crea una tarjeta con la textura dada. Todos los números van en píxeles de diseño, como antes.
# foot = cuántos píxeles por debajo del punto de colocación queda el borde inferior del dibujo.
static func make_sprite(tex_path: String, sway: float, unique: bool, art_scale: float = 0.5) -> Array:
	var tex := load(tex_path) as Texture2D
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = art_scale * W.S
	s.offset = Vector2(0.0, tex.get_height() / 2.0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := _material(sway, unique)
	m.set_shader_parameter("tex", tex)
	s.material_override = m
	return [s, m, tex]

static func make(tex_path: String, pos: Vector2, radius: float = 0.0, sway: float = 0.0,
		fade_h: float = 0.0, foot: float = 6.0, art_scale: float = 0.5) -> Prop25D:
	var p := Prop25D.new()
	p.position = W.to3(pos)
	p.fade_height = fade_h
	# Los que se desvanecen necesitan su propio material; el resto lo comparte.
	var made := make_sprite(tex_path, sway, fade_h > 0.0, art_scale)
	p.sprite = made[0]
	p.mat = made[1]
	var tex: Texture2D = made[2]
	p.sprite.position = Vector3(0.0, 0.0, foot * W.S)
	p.add_child(p.sprite)
	if radius > 0.0:
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius * W.S
		cyl.height = 2.0
		shape.shape = cyl
		shape.position = Vector3(0, 1.0, 0)
		p.add_child(shape)
	var sw := tex.get_width() * art_scale * W.S * 0.85
	var sh := Fx.contact_shadow(p, sw, sw * 0.5, 0.3)
	sh.position.z = foot * W.S - 0.05
	p.half_width = tex.get_width() * art_scale * 0.35
	return p

func _ready() -> void:
	set_process(fade_height > 0.0)

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
		return
	var pp := W.xz(player.global_position)
	var mp := W.xz(global_position)
	var dx := absf(pp.x - mp.x)
	var dy := mp.y - pp.y     # >0: el árbol está más cerca de la cámara que el jugador
	var behind := dx < half_width and dy > 0.0 and dy < fade_height
	alpha = move_toward(alpha, 0.42 if behind else 1.0, delta * 4.0)
	mat.set_shader_parameter("fade", alpha)
