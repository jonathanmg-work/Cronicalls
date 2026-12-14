class_name CamRig
extends Node3D

# Cámara en perspectiva inclinada que sigue al jugador (sensación 2.5D). Mira siempre hacia el
# "norte" (-Z), así las direcciones del juego (arriba/abajo/izquierda/derecha) no cambian.

var target: Node3D
var bounds := Rect2()      # límites del mundo en metros: la cámara no enseña fuera del mapa
var margin := Vector2(7.0, 4.0)
var cam: Camera3D
var look_ahead := Vector3.ZERO

# Efectos de impacto (se suman y se amortiguan solos; ver Fx.shake / Fx.punch)
var shake_amp := 0.0       # amplitud del temblor en metros
var shake_dur := 0.01
var shake_t := 0.0
var kick := Vector2.ZERO   # empujón direccional (se relaja rápido)
var fov_punch := 0.0

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = W.FOV
	cam.near = 0.5
	cam.far = 260.0
	var pitch := deg_to_rad(W.PITCH)
	cam.position = Vector3(0.0, sin(pitch) * W.DIST, cos(pitch) * W.DIST)
	cam.rotation = Vector3(-pitch, 0.0, 0.0)
	cam.current = true
	add_child(cam)

# strength en píxeles de diseño. Un temblor nuevo solo sustituye al actual si es más fuerte que lo que queda de él.
func add_shake(strength: float, duration: float, dir: Vector2 = Vector2.ZERO) -> void:
	var amp := strength * W.S
	var current := shake_amp * (shake_t / shake_dur) if shake_t > 0.0 else 0.0
	if amp >= current:
		shake_amp = amp
		shake_dur = maxf(duration, 0.05)
		shake_t = shake_dur
	if dir != Vector2.ZERO:
		kick += dir.normalized() * amp * 0.9

func add_punch(degrees: float) -> void:
	fov_punch = maxf(fov_punch, degrees)

func _focus() -> Vector3:
	var p := target.global_position + look_ahead
	p.y = 0.0
	if bounds.size != Vector2.ZERO:
		var lo := bounds.position + margin
		var hi := bounds.end - margin
		p.x = clampf(p.x, lo.x, maxf(lo.x, hi.x)) if hi.x > lo.x else bounds.get_center().x
		p.z = clampf(p.z, lo.y, maxf(lo.y, hi.y)) if hi.y > lo.y else bounds.get_center().y
	return p

func snap() -> void:
	if target != null:
		global_position = _focus()

func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var v := Vector3.ZERO
	if "velocity" in target:
		v = target.velocity
		v.y = 0.0
	look_ahead = look_ahead.lerp(v * 0.35, 1.0 - exp(-delta * 3.0))
	global_position = global_position.lerp(_focus(), 1.0 - exp(-delta * 8.0))
	# Temblor + empujón + zoom de impacto
	if shake_t > 0.0 or kick.length() > 0.001 or fov_punch > 0.01:
		var k := 0.0
		if shake_t > 0.0:
			shake_t = maxf(shake_t - delta, 0.0)
			k = shake_amp * (shake_t / shake_dur)
		kick = kick.lerp(Vector2.ZERO, 1.0 - exp(-delta * 14.0))
		cam.h_offset = randf_range(-1.0, 1.0) * k + kick.x
		cam.v_offset = randf_range(-1.0, 1.0) * k + kick.y
		fov_punch = lerpf(fov_punch, 0.0, 1.0 - exp(-delta * 9.0))
		cam.fov = W.FOV - fov_punch
	elif cam.h_offset != 0.0 or cam.v_offset != 0.0 or cam.fov != W.FOV:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		cam.fov = W.FOV
