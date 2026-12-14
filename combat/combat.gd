class_name Combat

# Utilidades compartidas del sistema de combate (todo estático, sin nodos):
#  - listas de jugadores y enemigos en caché (una consulta de grupos por fotograma de física, no una por enemigo)
#  - "turnos de ataque": solo unos pocos enemigos atacan a la vez; el resto rodea y espera
#  - consulta de arco para los golpes del jugador
#  - creación del diccionario de golpe ("hit info") que viaja jugador -> enemigo (y por red)
#  - efectos de área compartidos entre el anfitrión y los clientes (play_fx)

const MAX_MELEE_ATTACKERS := 2
const MAX_RANGED_ATTACKERS := 2

static var _frame := -1
static var _targets: Array = []
static var _enemies: Array = []
static var _epos := PackedVector3Array()   # posiciones de los enemigos al inicio del fotograma (para separarlos sin leer el nodo)
static var _tokens := {}          # id de instancia del enemigo -> tipo de turno ("melee" / "ranged")

# ------------------------------------------------------------------ cachés por fotograma
static func _refresh(tree: SceneTree) -> void:
	var f := Engine.get_physics_frames()
	if f == _frame:
		return
	_frame = f
	_targets.clear()
	for group in ["player", "remote_player"]:
		for p in tree.get_nodes_in_group(group):
			var h = p.get("health")
			if h != null and h.current > 0:
				_targets.append(p)
	_enemies = tree.get_nodes_in_group("enemies")
	_epos.resize(_enemies.size())
	for i in _enemies.size():
		_epos[i] = _enemies[i].global_position

# Jugadores vivos (el local y las copias de los demás jugadores).
static func targets(tree: SceneTree) -> Array:
	_refresh(tree)
	return _targets

static func enemies(tree: SceneTree) -> Array:
	_refresh(tree)
	return _enemies

static func enemy_positions(tree: SceneTree) -> PackedVector3Array:
	_refresh(tree)
	return _epos

static func nearest_target(tree: SceneTree, pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for p in targets(tree):
		var d := Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length_squared()
		if d < best_d:
			best_d = d
			best = p
	return best

# ------------------------------------------------------------------ turnos de ataque
static func request_token(e: Node, kind: String = "melee") -> bool:
	var id := e.get_instance_id()
	if _tokens.get(id, "") == kind:
		return true
	var n := 0
	for k in _tokens.keys():
		if not is_instance_id_valid(k):
			_tokens.erase(k)
		elif _tokens[k] == kind:
			n += 1
	var cap := MAX_MELEE_ATTACKERS if kind == "melee" else MAX_RANGED_ATTACKERS
	if n >= cap:
		return false
	_tokens[id] = kind
	return true

static func release_token(e: Node) -> void:
	_tokens.erase(e.get_instance_id())

static func has_token(e: Node) -> bool:
	return _tokens.has(e.get_instance_id())

static func attackers_now() -> int:
	var n := 0
	for k in _tokens.keys():
		if is_instance_id_valid(k):
			n += 1
		else:
			_tokens.erase(k)
	return n

# ------------------------------------------------------------------ golpes
# Información de un golpe. dir = de quien golpea hacia el golpeado (plano del suelo).
static func hit(amount: int, dir: Vector2, power: float = 1.0, stun: float = 0.0, crit: bool = false, poise: int = 1) -> Dictionary:
	return {"amount": amount, "dir": dir, "power": power, "stun": stun, "crit": crit, "poise": poise}

# Enemigos dentro de un arco frontal. reach en píxeles de diseño medido desde el borde del cuerpo.
# arc_deg = ángulo total (360 = alrededor). Los que están pegados al jugador siempre cuentan.
static func in_arc(tree: SceneTree, origin: Vector3, dir: Vector2, reach: float, arc_deg: float) -> Array:
	var out: Array = []
	var half := deg_to_rad(arc_deg * 0.5)
	var o := W.xz(origin)
	for e in enemies(tree):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		var v: Vector2 = W.xz(e.global_position) - o
		var d := v.length()
		if d - 10.0 > reach:
			continue
		if arc_deg >= 359.0 or d < 14.0 or absf(dir.angle_to(v)) <= half:
			out.append(e)
	return out

# Magnetismo de apuntado: si hay un enemigo cerca y casi en la dirección elegida, gira hacia él.
static func assist_dir(tree: SceneTree, origin: Vector3, dir: Vector2, max_range: float, max_angle_deg: float) -> Vector2:
	var best: Node3D = null
	var best_score := INF
	var o := W.xz(origin)
	var lim := deg_to_rad(max_angle_deg)
	for e in enemies(tree):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		var v: Vector2 = W.xz(e.global_position) - o
		var d := v.length()
		if d > max_range or d < 1.0:
			continue
		var ang := absf(dir.angle_to(v))
		if ang > lim:
			continue
		var score := d + ang * 60.0     # prefiere el más cercano y el más alineado
		if score < best_score:
			best_score = score
			best = e
	if best == null:
		return dir
	return (W.xz(best.global_position) - o).normalized()

# ------------------------------------------------------------------ efectos de área compartidos
# kind 1 = aviso de círculo (a = radio m, b = duración), 2 = impacto de golpe al suelo (a = radio m),
# 3 = rugido de cambio de fase (a = radio m). Se ejecutan en todos los jugadores (ver Net.broadcast_fx).
static func play_fx(world: Node, kind: int, pos: Vector3, a: float, b: float = 0.0) -> void:
	if world == null or not world.is_inside_tree():
		return
	match kind:
		1:
			Fx.warn_circle(world, pos, a, b)
			Sfx.play("warn", -3.0, 0.7)
		2:
			Fx.ring(world, pos, Color(1.0, 0.55, 0.25, 0.95), a, 0.45)
			Fx.ring(world, pos, Color(1.0, 0.9, 0.6, 0.8), a * 0.6, 0.3)
			Fx.burst(world, pos + Vector3(0, 0.3, 0), Color(0.9, 0.75, 0.5), 14)
			Fx.light_flash(world, pos + Vector3(0, 0.8, 0), Color(1.0, 0.6, 0.3), 3.0, 7.0, 0.35)
			Sfx.play("charge", -2.0, 0.6)
			shake_if_near(world, pos, 6.0, 0.4, 700.0)
		3:
			Fx.ring(world, pos, Color(0.9, 0.4, 1.0, 0.95), a, 0.7)
			Fx.light_flash(world, pos + Vector3(0, 1.0, 0), Color(0.8, 0.4, 1.0), 3.5, 8.0, 0.6)
			Sfx.play("levelup", -4.0, 0.5)
			shake_if_near(world, pos, 5.0, 0.6, 900.0)

# Sacude la cámara solo si el efecto ocurre cerca de ella (px de diseño).
static func shake_if_near(world: Node, pos: Vector3, strength: float, dur: float, max_px: float) -> void:
	var cam := world.get_viewport().get_camera_3d()
	if cam == null:
		return
	if W.dist(cam.get_parent().global_position, pos) <= max_px:
		Fx.shake(cam, strength, dur)
