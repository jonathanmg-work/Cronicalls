class_name SheetAnim
extends Sprite3D

# Sprite 2D dentro de un mundo 3D: siempre mira a la cámara (billboard) pero se mantiene vertical.
# Hoja de 4 columnas x 3 filas (abajo, arriba, lado derecho). Lee velocidad y dirección del nodo
# padre, así sirve para jugador, enemigos y NPC. Añade rebote al caminar y respiración en reposo.

const FPS := 8.0

var t := 0.0
var life := randf() * 10.0
var last_dir := Vector2.DOWN
var base_scale := Vector3.ONE
var pop := Vector2.ZERO      # aplastamiento extra (x ancho, y alto) que se amortigua solo
var kick := Vector3.ZERO     # empujón del dibujo (estocada / retroceso) que vuelve solo a 0
var last_col := 0

func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	pixel_size = W.PX
	shaded = true
	double_sided = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fit_to_ground()
	base_scale = Vector3(1.0, W.STRETCH, 1.0)
	scale = base_scale

# Coloca el borde inferior del dibujo sobre el suelo (justo en el origen del nodo).
func fit_to_ground() -> void:
	if texture == null:
		return
	var frame_h := float(texture.get_height()) / float(maxi(vframes, 1))
	offset = Vector2(0.0, frame_h * 0.5 - 3.0)

func _process(delta: float) -> void:
	life += delta
	var p := get_parent()
	var v := Vector2.ZERO
	if "velocity" in p:
		var pv = p.velocity
		v = Vector2(pv.x, pv.z)
	var moving := v.length() > 0.15
	if moving:
		last_dir = v
	elif "facing" in p:
		last_dir = p.facing
	var row := 0
	if absf(last_dir.x) > absf(last_dir.y):
		row = 2
		flip_h = last_dir.x < 0.0
	else:
		flip_h = false
		row = 1 if last_dir.y < 0.0 else 0
	var col := 0
	var squash := 0.0
	if moving:
		t += delta * FPS
		col = int(t) % 4
		squash = absf(sin(t * PI / 2.0)) * 0.06 - 0.02
	else:
		t = 0.0
		squash = sin(life * 2.2) * 0.015
	if moving and col != last_col and (col == 0 or col == 2) and p.is_in_group("player"):
		Fx.dust(p.get_parent(), p.global_position)
	last_col = col
	frame = row * 4 + col
	pop = pop.lerp(Vector2.ZERO, 1.0 - exp(-delta * 12.0))
	kick = kick.lerp(Vector3.ZERO, 1.0 - exp(-delta * 11.0))
	position = kick
	scale = Vector3(base_scale.x * (1.0 + squash * 0.7 + pop.x), base_scale.y * (1.0 - squash + pop.y), 1.0)

# Reacción de golpe: aplasta el dibujo y lo empuja un poco en la dirección dada (plano XZ).
func hit_react(dir: Vector2, strength: float = 1.0) -> void:
	pop = Vector2(0.28, -0.24) * strength
	kick = Vector3(dir.x, 0.0, dir.y) * 0.28 * strength

# Estocada: estira y empuja hacia delante (ataques).
func lunge(dir: Vector2, strength: float = 1.0) -> void:
	pop = Vector2(-0.1, 0.16) * strength
	kick = Vector3(dir.x, 0.0, dir.y) * 0.4 * strength
