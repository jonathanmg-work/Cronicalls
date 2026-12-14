class_name Projectile
extends Node3D
# Proyectil de los enemigos a distancia y del jefe. Se mueve a mano (sin física): barato incluso con muchos.
# El anfitrión (o el juego en solitario) decide el daño; en un cliente es solo un dibujo ("visual_only").

var dir := Vector3.FORWARD      # dirección unitaria en el plano del suelo
var speed := 6.0                # metros por segundo
var damage := 1
var life := 2.6
var radius := 0.55              # metros
var visual_only := false
var color := Color(0.75, 0.4, 1.0)
var _pierced: Array = []        # jugadores que esquivaron este proyectil (para no avisarles dos veces)

func _ready() -> void:
	var glow := Sprite3D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.pixel_size = 1.0 / 256.0
	glow.scale = Vector3.ONE * 1.1
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.no_depth_test = true
	glow.modulate = color
	glow.position.y = 0.7
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	var core := Sprite3D.new()
	core.texture = load("res://assets/fx/glow.png")
	core.pixel_size = 1.0 / 256.0
	core.scale = Vector3.ONE * 0.45
	core.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	core.shaded = false
	core.no_depth_test = true
	core.modulate = Color(1, 1, 1, 0.95)
	core.position.y = 0.7
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)

static func spawn(parent: Node, pos: Vector3, direction: Vector2, spd_px: float, dmg: int, col: Color, visual: bool = false) -> Projectile:
	var p := Projectile.new()
	p.dir = Vector3(direction.x, 0.0, direction.y).normalized()
	p.speed = spd_px * W.S
	p.damage = dmg
	p.color = col
	p.visual_only = visual
	parent.add_child(p)
	p.global_position = Vector3(pos.x, 0.0, pos.z)
	return p

func _physics_process(delta: float) -> void:
	global_position += dir * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if visual_only:
		return
	for t in Combat.targets(get_tree()):
		if _pierced.has(t):
			continue
		var d := Vector2(t.global_position.x - global_position.x, t.global_position.z - global_position.z).length()
		if d > radius + 0.3:
			continue
		var landed := true
		if t.has_method("take_hit"):
			landed = t.take_hit(damage, Vector2(dir.x, dir.z), 0.8, self)
		if landed:
			Fx.burst(get_parent(), global_position + Vector3(0, 0.7, 0), color, 8)
			queue_free()
			return
		_pierced.append(t)   # esquivado: el proyectil sigue de largo
