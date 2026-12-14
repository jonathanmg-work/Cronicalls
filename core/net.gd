extends Node

# Multijugador cooperativo en línea (autoload "Net").
#  - El anfitrión (host) simula los enemigos y el jefe; los demás ven copias ("marionetas") que se mueven según
#    lo que manda el host. Cada jugador controla su propio personaje y manda su posición a los demás.
#  - Cada jugador conserva su propio personaje, inventario y misiones. Al caer un enemigo, TODOS reciben la XP y el
#    progreso de misión, y cada uno tira su propio botín (los objetos del suelo son individuales).
#  - Sin sala creada (active = false) el juego funciona exactamente igual que antes, en solitario.
# Todo viaja por UDP (ENet). Puerto por defecto: 7777.

signal joined_ok              # (cliente) la conexión con el anfitrión se estableció
signal join_failed
signal roster_changed
signal host_left

const PORT := 7777
const MAX_PLAYERS := 4
const COLORS := [Color(1, 1, 1), Color(1.0, 0.72, 0.72), Color(0.72, 0.86, 1.0), Color(0.76, 1.0, 0.76)]
const START_POS := Vector2(300, 800)   # donde reaparece un jugador caído (en píxeles de diseño)

var active := false
var is_host := false
var ui_blocking := false              # un menú está abierto (en línea no se pausa el mundo)
var world: Node3D
var order: Array = []                 # ids de los jugadores; el primero es el anfitrión
var puppets := {}                     # id -> nodo Player (marioneta)
var send_t := 0.0
var enemy_t := 0.0
var time_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): joined_ok.emit())
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# ---------------------------------------------------------------- pausa
# En línea no se pausa el mundo (los demás siguen jugando): solo se bloquea tu propio personaje.
func set_paused(v: bool) -> void:
	if active:
		ui_blocking = v
		if not v:
			get_tree().paused = false   # por si el menú principal lo pausó antes de entrar en línea
	else:
		get_tree().paused = v

func is_paused() -> bool:
	return get_tree().paused or ui_blocking

# ---------------------------------------------------------------- conexión
func host(port: int = PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	active = true
	is_host = true
	order = [1]
	return OK

func join(ip: String, port: int = PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	active = true
	is_host = false
	return OK

func leave() -> void:
	for id in puppets.keys():
		_remove_puppet(id)
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	active = false
	is_host = false
	ui_blocking = false
	order = []
	world = null

func local_ips() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if "." in a and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out

func my_id() -> int:
	return multiplayer.get_unique_id() if active else 1

func slot(id: int) -> int:
	return maxi(order.find(id), 0)

func display_name(id: int) -> String:
	return "Jugador %d" % (slot(id) + 1)

func local_player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D

# Jugador vivo más cercano (local o marioneta): a quien persiguen los enemigos.
func nearest_player(pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var candidates: Array = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_player")
	for p in candidates:
		var h := p.get_node_or_null("Health") as Health
		if h != null and h.current <= 0:
			continue
		var d := Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length_squared()
		if d < best_d:
			best_d = d
			best = p
	return best

# El mundo (overworld) se registra al crearse.
func register_world(w: Node3D) -> void:
	world = w
	if not active:
		return
	if not is_host:
		# Los enemigos de un cliente son copias: los mueve el anfitrión.
		for e in get_tree().get_nodes_in_group("enemies"):
			e.puppet = true
		rpc_id(1, "rpc_hello")
	roster_changed.emit()

# ---------------------------------------------------------------- altas y bajas
func _on_peer_connected(id: int) -> void:
	if is_host and not order.has(id):
		order.append(id)
		rpc("rpc_roster", order)
		roster_changed.emit()

func _on_peer_disconnected(id: int) -> void:
	_remove_puppet(id)
	if is_host:
		order.erase(id)
		rpc("rpc_roster", order)
	roster_changed.emit()

func _on_connection_failed() -> void:
	leave()
	join_failed.emit()

func _on_server_disconnected() -> void:
	leave()
	host_left.emit()

func _remove_puppet(id: int) -> void:
	if puppets.has(id):
		if is_instance_valid(puppets[id]):
			puppets[id].queue_free()
		puppets.erase(id)

func _ensure_puppet(id: int) -> Node3D:
	if puppets.has(id) and is_instance_valid(puppets[id]):
		return puppets[id]
	if world == null:
		return null
	var p: Node3D = load("res://player/player.tscn").instantiate()
	p.puppet = true
	p.peer_id = id
	p.name = "Remoto%d" % id
	world.add_child(p)
	puppets[id] = p
	var me := local_player()
	if me != null:
		me.add_collision_exception_with(p)    # los jugadores no se bloquean entre sí
		p.add_collision_exception_with(me)
	return p

# ---------------------------------------------------------------- RPC: sala
@rpc("authority", "reliable")
func rpc_roster(ids: Array) -> void:
	order = ids
	roster_changed.emit()

# Un cliente ya cargó el mundo: el anfitrión le cuenta lo que ya ocurrió.
@rpc("any_peer", "reliable")
func rpc_hello() -> void:
	if not is_host or world == null:
		return
	var id := multiplayer.get_remote_sender_id()
	var atmos = world.get("atmos")
	var day: float = atmos.day if atmos != null else 0.36
	rpc_id(id, "rpc_welcome", SaveSystem.defeated, day, order)

@rpc("authority", "reliable")
func rpc_welcome(defeated: Array, day: float, ids: Array) -> void:
	order = ids
	if world == null:
		return
	for n in defeated:
		var e := world.get_node_or_null(String(n))
		if e != null and e.is_in_group("enemies"):
			e.remove_from_group("enemies")
			e.queue_free()
	var atmos = world.get("atmos")
	if atmos != null:
		atmos.day = day
	roster_changed.emit()

@rpc("authority", "unreliable")
func rpc_time(day: float) -> void:
	if world == null:
		return
	var atmos = world.get("atmos")
	if atmos != null:
		atmos.day = day

# ---------------------------------------------------------------- RPC: jugadores
@rpc("any_peer", "unreliable")
func rpc_pstate(pos: Vector3, vel: Vector3, face: Vector2, hp: int, max_hp: int, level: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	var p := _ensure_puppet(id)
	if p != null:
		p.apply_net_state(pos, vel, face, hp, max_hp, level)

@rpc("any_peer", "reliable")
func rpc_pattack(dir: Vector2, special: bool, step: int) -> void:
	var p := _ensure_puppet(multiplayer.get_remote_sender_id())
	if p != null:
		p.net_attack(dir, special, clampi(step, 0, 2))

# El anfitrión avisa a un jugador de que un enemigo le ha golpeado.
@rpc("authority", "reliable")
func rpc_damage(amount: int, dir: Vector2, power: float) -> void:
	var me := local_player()
	if me != null and me.has_method("hurt_from_net"):
		me.hurt_from_net(clampi(amount, 1, 30), dir, clampf(power, 0.0, 3.0))

func damage_player(id: int, amount: int, dir: Vector2 = Vector2.ZERO, power: float = 1.0) -> void:
	if id == my_id():
		var me := local_player()
		if me != null:
			me.hurt_from_net(amount, dir, power)
	else:
		rpc_id(id, "rpc_damage", amount, dir, power)

func send_attack(dir: Vector2, special: bool = false, step: int = 0) -> void:
	if active and not puppets.is_empty():
		rpc("rpc_pattack", dir, special, step)

# ---------------------------------------------------------------- RPC: enemigos
# Golpe de un jugador a un enemigo (info viene de Combat.hit). En solitario o como anfitrión se aplica directo;
# un cliente se lo pide al anfitrión.
func hit_enemy(enemy: Node, info: Dictionary) -> void:
	if not active or is_host:
		if enemy.has_method("take_hit"):
			enemy.take_hit(info)
	else:
		rpc_id(1, "rpc_hit", String(enemy.name), int(info["amount"]), info["dir"], float(info["power"]),
			bool(info["crit"]), float(info["stun"]), int(info["poise"]))

@rpc("any_peer", "reliable")
func rpc_hit(enemy_name: String, dmg: int, dir: Vector2, power: float, crit: bool, stun: float, poise: int) -> void:
	if not is_host or world == null:
		return
	var e := world.get_node_or_null(enemy_name)
	if e == null or not e.is_in_group("enemies") or not e.has_method("take_hit"):
		return
	e.take_hit(Combat.hit(clampi(dmg, 1, 160), dir.limit_length(1.0), clampf(power, 0.0, 3.0), clampf(stun, 0.0, 1.5), crit, clampi(poise, 0, 5)))

func broadcast_hurt(enemy: Node) -> void:
	if active and is_host:
		var info: Dictionary = enemy.last_info
		rpc("rpc_enemy_hurt", String(enemy.name), int(info.get("amount", 1)), (enemy.get_node("Health") as Health).current,
			info.get("dir", Vector2.ZERO), float(info.get("power", 1.0)), bool(info.get("crit", false)))

@rpc("authority", "reliable")
func rpc_enemy_hurt(enemy_name: String, amount: int, hp: int, dir: Vector2, power: float, crit: bool) -> void:
	if world == null:
		return
	var e := world.get_node_or_null(enemy_name)
	if e == null or not e.is_in_group("enemies"):
		return
	e.last_info = Combat.hit(amount, dir, power, 0.0, crit)
	var h := e.get_node("Health") as Health
	h.current = hp
	h.damaged.emit(amount)
	h.changed.emit(hp, h.max_health)

# Proyectil de un enemigo a distancia: los clientes solo muestran el efecto; el daño lo decide cada jugador.
func broadcast_projectile(pos: Vector3, dir: Vector2, spd: float, col: Color) -> void:
	if active and is_host:
		rpc("rpc_projectile", pos, dir, spd, col)

@rpc("authority", "reliable")
func rpc_projectile(pos: Vector3, dir: Vector2, spd: float, col: Color) -> void:
	if world != null:
		Projectile.spawn(world, pos, dir, spd, 1, col, true)

# Efecto de área (avisos y ondas de los jefes) en todos los jugadores.
func broadcast_fx(kind: int, pos: Vector3, a: float, b: float = 0.0) -> void:
	if active and is_host:
		rpc("rpc_fx", kind, pos, a, b)

@rpc("authority", "reliable")
func rpc_fx(kind: int, pos: Vector3, a: float, b: float) -> void:
	if world != null:
		Combat.play_fx(world, kind, pos, a, b)

func broadcast_died(enemy: Node) -> void:
	rpc("rpc_enemy_died", String(enemy.name))

@rpc("authority", "reliable", "call_local")
func rpc_enemy_died(enemy_name: String) -> void:
	if world == null:
		return
	var e := world.get_node_or_null(enemy_name)
	if e != null and e.has_method("finish_death") and e.is_in_group("enemies"):
		e.finish_death()

@rpc("authority", "unreliable")
func rpc_enemies(snap: Array) -> void:
	if world == null:
		return
	for s in snap:
		var e := world.get_node_or_null(String(s[0]))
		if e == null or not e.is_in_group("enemies"):
			continue
		e.net_pos = s[1]
		e.net_vel = s[2]
		var h := e.get_node("Health") as Health
		if h.current != s[3]:
			h.current = s[3]
			h.changed.emit(h.current, h.max_health)
		if e.has_method("net_state"):
			e.net_state(s[4])

# ---------------------------------------------------------------- bucle
func _process(delta: float) -> void:
	if not active or world == null:
		return
	var me := local_player()
	send_t += delta
	if send_t >= 0.05 and me != null:
		send_t = 0.0
		var h := me.get_node("Health") as Health
		var st := me.get_node("Stats") as CharacterStats
		rpc("rpc_pstate", me.global_position, me.velocity, me.facing, h.current, h.max_health, st.level)
	if is_host:
		enemy_t += delta
		if enemy_t >= 0.066:
			enemy_t = 0.0
			var snap := []
			for e in get_tree().get_nodes_in_group("enemies"):
				var st2: int = e.net_code() if e.has_method("net_code") else 0
				snap.append([String(e.name), e.global_position, e.velocity, (e.get_node("Health") as Health).current, st2])
			rpc("rpc_enemies", snap)
		time_t += delta
		if time_t >= 4.0:
			time_t = 0.0
			var atmos = world.get("atmos")
			if atmos != null:
				rpc("rpc_time", atmos.day)
