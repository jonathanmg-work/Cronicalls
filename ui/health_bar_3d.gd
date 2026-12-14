class_name HealthBar3D
extends Node3D

# Barra de vida flotante sobre un enemigo (mira a la cámara); aparece al recibir daño y se oculta después.

static var _white: ImageTexture

var health: Health
var shown := 0.0
var width := 34.0
var bar_h := 7.0
var back: Sprite3D
var fill: Sprite3D
var shine: Sprite3D

static func _tex() -> ImageTexture:
	if _white == null:
		var img := Image.create(64, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	return _white

func _quad(color: Color, prio: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _tex()
	s.region_enabled = true
	s.pixel_size = W.S
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = prio
	s.modulate = color
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	return s

func _ready() -> void:
	position = Vector3(0.0, 1.6, 0.0)
	back = _quad(Color(0.1, 0.04, 0.08, 0.95), 1)
	back.region_rect = Rect2(0, 0, width + 3.0, bar_h + 3.0)
	fill = _quad(Color(1.0, 0.32, 0.55), 2)
	shine = _quad(Color(1.0, 0.62, 0.78), 3)
	health = get_parent().get_node("Health")
	health.damaged.connect(func(_a):
		shown = 3.0
		set_process(true))
	visible = false
	set_process(false)   # solo trabaja mientras la barra se ve

func _process(delta: float) -> void:
	if shown <= 0.0 or health.current <= 0:
		visible = false
		set_process(false)
		return
	shown -= delta
	visible = true
	var f := float(health.current) / float(maxi(health.max_health, 1))
	var w := maxf(width * f, 0.5)
	var x := (-width / 2.0 + w / 2.0) * W.S
	fill.region_rect = Rect2(0, 0, w, bar_h)
	fill.position = Vector3(x, 0.0, 0.0)
	shine.region_rect = Rect2(0, 0, w, 2.5)
	shine.position = Vector3(x, (bar_h - 2.5) / 2.0 * W.S, 0.0)
