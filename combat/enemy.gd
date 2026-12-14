class_name Enemy
extends CharacterBody3D

# Enemigo con máquina de estados. Velocidades y distancias en píxeles de diseño (se pasan a metros con W.S).
#
#  IDLE     quieto y dormido hasta que un jugador entra en su radio de detección (los vecinos despiertan juntos)
#  CHASE    se acerca; al llegar a su distancia de combate RODEA al jugador esperando turno. Solo unos pocos
#           enemigos atacan a la vez (turnos de ataque, ver Combat.request_token)
#  WINDUP   aviso del ataque (se pone rojo, "!", línea en el suelo). Golpearlo a tiempo lo interrumpe
#  STRIKE   embestida en línea recta (cuerpo a cuerpo) o disparo de un proyectil (a distancia)
#  RECOVER  queda expuesto unos instantes tras atacar: es la ventana para castigarlo (+daño)
#  STAGGER  aturdido por un golpe fuerte o por romper su "poise"
#  RETURN   el jugador se alejó demasiado: vuelve a su sitio y se cura
#  DEAD     animación de muerte
#
# En multijugador solo el anfitrión ejecuta la IA; el cliente ve una copia (puppet) que sigue sus snapshots.

enum S { IDLE, CHASE, WINDUP, STRIKE, RECOVER, STAGGER, RETURN, DEAD }

const SLEEP_PX := 1000.0      # más lejos que esto no se dibuja ni se anima (la cámara ve ~400 px)

@export_enum("melee", "ranged") var archetype := "melee"
@export var speed: float = 60.0
@export var touch_damage: int = 1
@export var detect_range: float = 200.0
@export var xp_reward: int = 20
@export var knock_scale: float = 1.0
@export var show_bar: bool = true
@export var kind: String = "goblin"   # tipo para las misiones

@export var windup := 0.5              # segundos de aviso
@export var strike_time := 0.24        # duración de la embestida
@export var strike_speed := 4.2        # multiplicador de velocidad en la embestida
@export var attack_range := 78.0       # distancia a la que empieza el aviso (cuerpo a cuerpo)
@export var hit_radius := 40.0         # distancia a la que la embestida conecta
@export var recover_time := 0.6        # tiempo expuesto tras atacar
@export var attack_cooldown := 1.1     # pausa entre ataques
@export var ring_dist := 150.0         # distancia a la que rodea esperando turno
@export var poise_max := 0             # golpes que aguanta antes de aturdirse (0 = siempre se aturde)
@export var projectile_speed := 210.0  # solo a distancia
@export var ranged_min := 130.0
@export var ranged_max := 270.0

var state: int = S.IDLE
var st_t := 0.0                         # tiempo en el estado actual
var target: Node3D
var home := Vector3.ZERO
var facing := Vector2.DOWN
var knock := Vector3.ZERO
var strike_dir := Vector3.ZERO
var wind_total := 0.5
var locked := false
var strike_done := false
var atk_cd := 0.0
var engaged := false
var engage_t := 0.0
var strafe_dir := 1.0
var strafe_t := 1.0
var stagger_t := 0.0
var poise := 0.0
var idle_t := 0.0
var asleep := false
var last_info: Dictionary = {}          # último golpe recibido (dirección, crítico...) para los efectos
var warn: Label3D
var _sep := Vector3.ZERO

# --- multijugador: en un cliente el enemigo es una copia que sigue al del anfitrión ---
var puppet := false
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var net_ready := false

@onready var health: Health = $Health
@onready var sprite: Sprite3D = $Sprite3D

func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	axis_lock_linear_y = true
	collision_layer = 2      # capa propia: los enemigos no chocan entre sí (se separan por código, mucho más barato)
	collision_mask = 1
	home = global_position
	idle_t = randf() * 0.2
	if show_bar:
		add_child(HealthBar3D.new())
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)

func _exit_tree() -> void:
	Combat.release_token(self)

# ------------------------------------------------------------------ bucle principal
func _physics_process(delta: float) -> void:
	if puppet:
		_puppet_step()
		return
	if state == S.DEAD:
		return
	if state == S.IDLE:
		idle_t -= delta
		if idle_t <= 0.0:
			idle_t = 0.14 + randf() * 0.1      # mirar alrededor 6 veces por segundo, no 60
			_scan()
		if knock.length_squared() > 0.0001:     # empujado estando quieto
			velocity = knock
			knock = knock.move_toward(Vector3.ZERO, 900.0 * W.S * delta)
			move_and_slide()
		return
	target = Combat.nearest_target(get_tree(), global_position)
	if target == null:
		velocity = Vector3.ZERO
		state = S.IDLE
		return
	atk_cd = maxf(atk_cd - delta, 0.0)
	_think(delta)
	velocity += knock
	knock = knock.move_toward(Vector3.ZERO, 900.0 * W.S * delta)
	velocity.y = 0.0
	move_and_slide()

# Mira si hay un jugador cerca: despierta / duerme el sprite según la distancia.
func _scan() -> void:
	var t := Combat.nearest_target(get_tree(), global_position)
	var d := INF if t == null else _dist_px(t)
	var far := d > SLEEP_PX
	if far != asleep:
		asleep = far
		sprite.set_process(not far)
	if t != null and d <= detect_range:
		target = t
		_aggro(true)

func _aggro(wake_others: bool) -> void:
	if state != S.IDLE and state != S.RETURN:
		return
	state = S.CHASE
	st_t = 0.0
	atk_cd = 0.5 + randf() * 0.35                # tiempo de reacción antes de atacar
	sprite.pop = Vector2(-0.1, 0.2)
	if wake_others:
		Sfx.play("warn", -16.0, 1.5)
		for e in Combat.enemies(get_tree()):         # la manada despierta junta
			if e != self and is_instance_valid(e) and e.has_method("_aggro") and e.state == S.IDLE \
					and W.dist(e.global_position, global_position) < 170.0:
				e._aggro(false)

func _think(delta: float) -> void:
	st_t += delta
	match state:
		S.CHASE:
			_think_chase(delta)
		S.WINDUP:
			_think_windup()
		S.STRIKE:
			_think_strike()
		S.RECOVER:
			velocity = Vector3.ZERO
			if st_t >= recover_time:
				_end_attack_cycle()
		S.STAGGER:
			velocity = Vector3.ZERO
			stagger_t -= delta
			if stagger_t <= 0.0:
				_set_tint(Color.WHITE)
				state = S.CHASE
				st_t = 0.0
				atk_cd = 0.4
		S.RETURN:
			_think_return()

# ------------------------------------------------------------------ utilidades
func _flat_to_target() -> Vector3:
	var v := target.global_position - global_position
	v.y = 0.0
	return v

func _dist_px(t: Node3D) -> float:
	return Vector2(t.global_position.x - global_position.x, t.global_position.z - global_position.z).length() / W.S

func _set_tint(c: Color) -> void:
	Fx.set_base(sprite, c)

func _separation() -> Vector3:
	# Se recalcula cada 3 fotogramas (repartido entre enemigos) con las posiciones en caché de Combat.
	if (Engine.get_physics_frames() + get_instance_id()) % 3 == 0:
		var pos := Combat.enemy_positions(get_tree())
		var me := global_position
		var push := Vector3.ZERO
		for q in pos:
			var vx := me.x - q.x
			var vz := me.z - q.z
			var d2 := vx * vx + vz * vz
			if d2 > 0.0001 and d2 < 2.56:
				var d := sqrt(d2)
				push += Vector3(vx, 0.0, vz) / d * (1.6 - d)
		_sep = push.limit_length(1.0)
	return _sep

# ------------------------------------------------------------------ perseguir / rodear
func _think_chase(delta: float) -> void:
	var to := _flat_to_target()
	var d := to.length() / W.S
	var dir := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	facing = Vector2(dir.x, dir.z)
	if d > detect_range * 1.8 and not engaged:       # el jugador huyó: vuelve a casa
		state = S.RETURN
		return
	strafe_t -= delta
	if strafe_t <= 0.0:
		strafe_t = randf_range(1.4, 3.0)
		strafe_dir = -strafe_dir if randf() < 0.6 else strafe_dir
	var side := Vector3(-dir.z, 0.0, dir.x) * strafe_dir
	var v := Vector3.ZERO
	if archetype == "ranged":
		if d < ranged_min:
			v = -dir * 1.15 + side * 0.4              # demasiado cerca: retrocede
		elif d > ranged_max:
			v = dir
		else:
			v = side * 0.55 + dir * clampf((d - (ranged_min + ranged_max) * 0.5) / 200.0, -0.3, 0.3)
		if atk_cd <= 0.0 and d <= ranged_max + 40.0 and d >= ranged_min * 0.7 and Combat.request_token(self, "ranged"):
			_start_windup()
			return
	elif engaged:
		engage_t -= delta
		v = dir * 1.1
		if d <= attack_range and atk_cd <= 0.0:
			_start_windup()
			return
		if engage_t <= 0.0:                           # no llegó a tiempo: cede el turno
			_disengage()
	else:
		if d > ring_dist * 1.15:
			v = dir                                   # aproximación
		else:
			v = side * 0.6 + dir * clampf((d - ring_dist) / 120.0, -0.5, 0.5)   # rodea esperando turno
			if atk_cd <= 0.0 and Combat.request_token(self, "melee"):
				engaged = true
				engage_t = 3.0
	velocity = (v + _separation() * 0.7) * speed * W.S

func _think_return() -> void:
	var to := home - global_position
	to.y = 0.0
	if to.length() / W.S < 12.0:
		velocity = Vector3.ZERO
		health.heal(health.max_health)
		state = S.IDLE
		return
	velocity = to.normalized() * speed * W.S * 0.9
	facing = Vector2(to.x, to.z).normalized()
	var t := Combat.nearest_target(get_tree(), global_position)
	if t != null and _dist_px(t) < detect_range * 0.9:
		state = S.CHASE
		atk_cd = 0.4

func _disengage() -> void:
	engaged = false
	Combat.release_token(self)
	atk_cd = attack_cooldown * 0.5

# ------------------------------------------------------------------ ataque
func _start_windup() -> void:
	state = S.WINDUP
	st_t = 0.0
	locked = false
	strike_done = false
	wind_total = windup * randf_range(0.92, 1.18)
	_state_visuals(S.CHASE, S.WINDUP)
	Sfx.play("warn", -9.0, 1.3 if archetype == "melee" else 0.9)

func _think_windup() -> void:
	velocity = Vector3.ZERO
	var to := _flat_to_target()
	facing = Vector2(to.x, to.z).normalized()
	if not locked and st_t >= wind_total - 0.2:       # 0.2 s antes del golpe la dirección queda fijada: se puede esquivar
		locked = true
		strike_dir = to.normalized() if to.length() > 0.01 else Vector3.FORWARD
		var len_m := (speed * strike_speed * strike_time * W.S + 0.7) if archetype == "melee" else 7.0
		Fx.warn_line(get_parent(), global_position, Vector2(strike_dir.x, strike_dir.z), len_m,
			0.9 if archetype == "melee" else 0.55, 0.22)
	if st_t >= wind_total:
		_start_strike()

func _start_strike() -> void:
	if archetype == "ranged":
		_fire()
		_enter_recover()
		return
	state = S.STRIKE
	st_t = 0.0
	sprite.lunge(Vector2(strike_dir.x, strike_dir.z), 1.6)
	Sfx.play("swing", -8.0, 0.8)

func _think_strike() -> void:
	velocity = strike_dir * speed * strike_speed * W.S
	if not strike_done and _dist_px(target) <= hit_radius:
		_deliver_hit()
	if st_t >= strike_time:
		_enter_recover()

func _deliver_hit() -> void:
	strike_done = true
	var dir := Vector2(strike_dir.x, strike_dir.z)
	if target.has_method("take_hit"):
		target.take_hit(touch_damage, dir, 1.0, self)   # jugador local o copia de otro jugador (player.gd / net.gd)
	else:
		var h := target.get_node_or_null("Health") as Health
		if h:
			h.take_damage(touch_damage)
	sprite.lunge(dir, 1.2)

func _fire() -> void:
	var dir := Vector2(strike_dir.x, strike_dir.z)
	var col := Color(0.75, 0.4, 1.0)
	var origin := global_position + Vector3(strike_dir.x, 0.0, strike_dir.z) * 0.5
	Projectile.spawn(get_parent(), origin, dir, projectile_speed, touch_damage, col)
	Net.broadcast_projectile(origin, dir, projectile_speed, col)
	sprite.lunge(dir, 1.3)
	Sfx.play("swing", -6.0, 1.6)
	Fx.burst(get_parent(), origin + Vector3(0, 0.7, 0), col, 6, dir)

func _enter_recover() -> void:
	state = S.RECOVER
	st_t = 0.0
	velocity = Vector3.ZERO
	_state_visuals(S.STRIKE, S.RECOVER)

func _end_attack_cycle() -> void:
	Combat.release_token(self)
	engaged = false
	state = S.CHASE
	st_t = 0.0
	atk_cd = attack_cooldown * randf_range(0.8, 1.35)

# Efectos de cada estado (también los usa el cliente al recibir el estado por red).
func _state_visuals(prev: int, s: int) -> void:
	if s == S.WINDUP:
		_set_tint(Color(1.0, 0.45, 0.4) if archetype == "melee" else Color(0.85, 0.5, 1.25))
		sprite.pop = Vector2(0.14, -0.22)           # se agacha como cargando el golpe
		_show_warn(true)
	elif prev == S.WINDUP or s == S.RECOVER:
		_show_warn(false)
		_set_tint(Color(1.0, 0.95, 0.75) if s == S.RECOVER else Color.WHITE)
	elif prev == S.RECOVER or prev == S.STAGGER:
		_set_tint(Color.WHITE)

func _show_warn(v: bool) -> void:
	if v and warn == null:
		warn = Label3D.new()
		warn.text = "!"
		warn.font_size = 72
		warn.pixel_size = 0.011
		warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		warn.no_depth_test = true
		warn.shaded = false
		warn.modulate = Color(1.0, 0.3, 0.25)
		warn.outline_size = 14
		warn.position = Vector3(0, 2.1, 0)
		add_child(warn)
	if warn:
		warn.visible = v

# ------------------------------------------------------------------ recibir golpes
# Solo el anfitrión (o el juego en solitario) llama a esto; ver Net.hit_enemy. info viene de Combat.hit().
func take_hit(info: Dictionary) -> void:
	if state == S.DEAD or puppet:
		return
	last_info = info
	var amt := int(info.get("amount", 1))
	if state == S.RECOVER or state == S.STAGGER:
		amt = roundi(amt * 1.25)                      # castigar a un enemigo expuesto hace más daño
	health.take_damage(maxi(amt, 1))

# Se ejecuta en TODOS los jugadores (el anfitrión por la señal de Health; los clientes desde Net.rpc_enemy_hurt).
func _on_damaged(amount: int) -> void:
	var info := last_info
	var dir: Vector2 = info.get("dir", Vector2.ZERO)
	if dir == Vector2.ZERO and target != null and is_instance_valid(target):
		dir = Vector2(global_position.x - target.global_position.x, global_position.z - target.global_position.z).normalized()
	var power: float = info.get("power", 1.0)
	var crit: bool = info.get("crit", false)
	var parent := get_parent()
	# ---- efectos
	Fx.flash(sprite, Color(4.0, 3.2, 1.2) if crit else Color(3, 3, 3))
	if sprite.has_method("hit_react"):
		sprite.hit_react(dir, 0.8 + 0.4 * power)
	Fx.impact(parent, global_position + Vector3(0, 0.9, 0), dir, Color(1.0, 0.82, 0.3) if crit else Color(1.0, 0.92, 0.6), 1.5 if crit else 0.8 + 0.3 * power)
	Fx.light_flash(parent, global_position + Vector3(0, 0.9, 0), Color(1.0, 0.82, 0.45), 1.8, 3.2, 0.18)
	Fx.damage_number(parent, global_position + Vector3(0, 1.5, 0), amount, Color(1.0, 0.95, 0.5), crit)
	Sfx.play("hit", -5.0, randf_range(0.92, 1.08) * (0.85 if power > 1.5 else 1.0))
	if puppet:
		return
	# ---- lógica (solo anfitrión / solitario)
	if Net.active and Net.is_host:
		Net.broadcast_hurt(self)
	if state == S.IDLE or state == S.RETURN:
		state = S.CHASE
		atk_cd = 0.3
	knock = Vector3(dir.x, 0.0, dir.y) * 230.0 * W.S * knock_scale * power
	poise += float(info.get("poise", 1))
	var broke := poise_max > 0 and poise >= float(poise_max)
	if poise_max <= 0 or broke:
		poise = 0.0
		_stagger(maxf(float(info.get("stun", 0.0)), 0.32), broke)

func _stagger(duration: float, _broke: bool = false) -> void:
	if state == S.DEAD:
		return
	var was_attacking := state == S.WINDUP or state == S.STRIKE
	state = S.STAGGER
	stagger_t = duration
	st_t = 0.0
	Combat.release_token(self)
	engaged = false
	_show_warn(false)
	_set_tint(Color(0.85, 0.92, 1.25))
	if was_attacking:
		Fx.float_text(get_parent(), global_position + Vector3(0, 2.0, 0), "¡Interrumpido!", Color(0.6, 0.95, 1.0), 14)
	elif duration > 0.5:
		Fx.float_text(get_parent(), global_position + Vector3(0, 2.0, 0), "¡Aturdido!", Color(0.6, 0.95, 1.0), 14)

# ------------------------------------------------------------------ red
func net_code() -> int:
	return state

# El cliente recibe el estado del anfitrión (15 veces por segundo) y solo cambia el aspecto.
func net_state(code: int) -> void:
	var s := code % 10
	if s == state:
		return
	var prev := state
	state = s
	_state_visuals(prev, s)

func _puppet_step() -> void:
	if net_pos != Vector3.ZERO:
		if not net_ready:
			net_ready = true
			global_position = net_pos
		global_position = global_position.lerp(net_pos, 0.3)
	velocity = net_vel
	if net_vel.length() > 0.1:
		facing = Vector2(net_vel.x, net_vel.z).normalized()

# ------------------------------------------------------------------ muerte
# Solo lo llama el anfitrión (o el juego en solitario). Avisa a todos de que el enemigo cayó.
func _on_died() -> void:
	if puppet:
		return
	if Net.active:
		Net.broadcast_died(self)     # cada jugador ejecuta finish_death() en su propio juego
	else:
		finish_death()

# Se ejecuta en TODOS los jugadores: XP y misión para el jugador local, su propio botín y la animación de muerte.
func finish_death() -> void:
	if not is_in_group("enemies"):
		return
	state = S.DEAD
	Combat.release_token(self)
	_show_warn(false)
	Sfx.play("die", -3.0, randf_range(0.9, 1.1))
	Fx.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color(1, 0.85, 0.5), 12)
	Fx.light_flash(get_parent(), global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.5), 2.2, 4.0, 0.35)
	SaveSystem.defeated.append(String(name))
	var p := get_tree().get_first_node_in_group("player")
	if p:
		var s := p.get_node_or_null("Stats") as CharacterStats
		if s:
			s.add_xp(xp_reward)
		var q := p.get_node_or_null("Quests") as QuestLog
		if q:
			q.report_kill(kind)
		var inv := p.get_node_or_null("Inventory") as Inventory
		if inv:
			var gold := randi_range(1, 3) + xp_reward / 12
			inv.add_gold(gold)
			Fx.float_text(get_parent(), global_position + Vector3(0, 1.4, 0), "+%d oro" % gold, Color(1.0, 0.85, 0.3), 14)
		if p.has_method("on_kill"):
			p.on_kill(self)
	for d in ItemData.DROPS:
		if randf() < d["chance"]:
			Pickup.spawn(get_parent(), global_position, d["id"])
			break
	# Animación de muerte: deja de moverse, se aplasta y se desvanece antes de desaparecer.
	remove_from_group("enemies")
	set_physics_process(false)
	set_process(false)
	$CollisionShape3D.set_deferred("disabled", true)
	for c in get_children():
		if c is HealthBar3D:
			c.visible = false
			c.set_process(false)
	sprite.set_process(false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sprite, "scale", Vector3(sprite.scale.x * 1.35, 0.12, 1.0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.32).set_delay(0.08)
	tw.chain().tween_callback(queue_free)
