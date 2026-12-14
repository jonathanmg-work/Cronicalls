extends CharacterBody3D

@export var speed: float = 120.0
@export var whirlwind_radius: float = 48.0
@export var whirlwind_cooldown: float = 4.0

var facing := Vector2.DOWN   # dirección en el plano del suelo (x, z)
var attacking := false       # true durante un mandoble (no se puede empezar otro hasta cancel_at)
var whirlwind_ready := true
var quests: QuestLog
var inventory: Inventory

# --- multijugador (ver core/net.gd) ---
var puppet := false          # true = es la copia de otro jugador (la mueve la red, no el teclado)
var peer_id := 0
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var net_first := true
var invuln := 0.0
var dodge_t := 0.0          # >0 mientras ruedas
var dodge_cd := 0.0
var dodge_dir := Vector2.ZERO
const DODGE_TIME := 0.30
const DODGE_COOLDOWN := 0.65
const DODGE_SPEED := 3.3    # multiplicador de la velocidad normal
var name_label: Label3D

# --- combate (ver combat/combat.gd) ---
signal combat_changed(rage: float, chain: int, rage_on: bool)
# paso del combo: [daño x, alcance px, arco º, duración, instante del golpe, instante en que ya se puede encadenar, avance, empuje, hitstop, temblor, aturdir, poise]
const COMBO := [
	{"dmg": 1.0, "reach": 28.0, "arc": 115.0, "dur": 0.22, "hit": 0.07, "cancel": 0.12, "step": 0.55, "knock": 1.2, "stop": 0.055, "shake": 1.6, "stun": 0.0, "poise": 1},
	{"dmg": 1.1, "reach": 28.0, "arc": 115.0, "dur": 0.22, "hit": 0.07, "cancel": 0.12, "step": 0.55, "knock": 1.3, "stop": 0.06, "shake": 1.8, "stun": 0.0, "poise": 1},
	{"dmg": 2.3, "reach": 36.0, "arc": 170.0, "dur": 0.42, "hit": 0.15, "cancel": 0.34, "step": 1.1, "knock": 2.4, "stop": 0.10, "shake": 3.4, "stun": 0.7, "poise": 3},
]
const BUFFER := 0.22          # una pulsación de ataque se recuerda este tiempo
const COMBO_WINDOW := 0.45    # tiempo para continuar el combo tras un mandoble
const SWING_MOVE := 0.45      # velocidad de movimiento mientras atacas
const RAGE_MAX := 100.0
const RAGE_TIME := 8.0
var combo_step := 0           # siguiente golpe del combo (0..2)
var combo_t := 0.0            # ventana restante para continuar el combo
var swing_t := 0.0            # tiempo dentro del mandoble actual
var swing_hit := false
var swing_info: Dictionary = {}
var buffer_t := 0.0
var rage := 0.0
var rage_t := 0.0             # >0 = Furia activa
var chain := 0                # golpes seguidos sin recibir daño
var chain_t := 0.0
var combat_t := 0.0           # segundos desde la última acción de combate
var punish_t := 0.0           # ventana de daño extra tras una esquiva perfecta
var stun_t := 0.0             # aturdido por un golpe
var knock := Vector3.ZERO
var blink := 0.0
var _hit_this_swing: Array = []

@onready var sprite: Sprite3D = $Sprite3D
@onready var health: Health = $Health
@onready var stats: CharacterStats = $Stats
@onready var skills: SkillTree = $Skills

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	axis_lock_linear_y = true
	collision_mask |= 2     # el jugador sí choca con los enemigos (capa 2)
	if puppet:
		_setup_puppet()
		return
	add_to_group("player")
	quests = QuestLog.new()
	quests.name = "Quests"
	add_child(quests)
	inventory = Inventory.new()
	inventory.name = "Inventory"
	add_child(inventory)
	add_child(InventoryMenu.new())
	add_child(SaveManager.new())
	health.died.connect(_on_died)
	health.damaged.connect(_on_hurt)
	stats.leveled_up.connect(_on_level_up)
	skills.changed.connect(_on_gear_changed)
	inventory.changed.connect(_on_gear_changed)
	health.set_max(_total_max_health(), true)

func _input(event: InputEvent) -> void:
	if puppet:
		return
	Controls.track_device(event)

# ---------------------------------------------------------------- copia de otro jugador
func _setup_puppet() -> void:
	add_to_group("remote_player")
	var slot := Net.slot(peer_id)
	Fx.set_base(sprite, Net.COLORS[slot % Net.COLORS.size()])
	health.max_health = 20
	health.current = 20
	add_child(HealthBar3D.new())
	name_label = Label3D.new()
	name_label.text = Net.display_name(peer_id)
	name_label.font_size = 48
	name_label.pixel_size = 0.0065
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	name_label.shaded = false
	name_label.outline_size = 12
	name_label.modulate = Net.COLORS[slot % Net.COLORS.size()]
	name_label.position = Vector3(0, 2.25, 0)
	add_child(name_label)

func apply_net_state(pos: Vector3, vel: Vector3, face: Vector2, hp: int, max_hp: int, _level: int) -> void:
	net_pos = pos
	net_vel = vel
	facing = face
	if net_first:
		net_first = false
		global_position = pos
	health.max_health = max_hp
	if hp < health.current:
		var diff := health.current - hp
		health.current = hp
		health.damaged.emit(diff)
		Fx.flash(sprite, Color(3.0, 0.4, 0.4))
		sprite.hit_react(Vector2(0, -0.6))
	else:
		health.current = hp
	health.changed.emit(hp, max_hp)
	sprite.modulate.a = 0.35 if hp <= 0 else 1.0

func net_attack(dir: Vector2, special: bool, step: int = 0) -> void:
	var parent := get_parent()
	if special:
		Fx.burst(parent, global_position + Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.4), 12)
		Fx.ring(parent, global_position, Color(1.0, 0.95, 0.6, 0.9), whirlwind_radius * W.S, 0.35)
		sprite.lunge(Vector2.ZERO, 1.4)
	else:
		var c: Dictionary = COMBO[clampi(step, 0, 2)]
		Fx.slash(parent, global_position + W.to3(dir * c["reach"] * 0.8), dir, step)
		sprite.lunge(dir, 1.0 + 0.25 * step)
	Sfx.play("swing", -12.0, randf_range(0.95, 1.1))

# Golpe recibido (de un enemigo, proyectil o ataque de jefe). Devuelve false si no te alcanzó (esquivado).
# En una copia de otro jugador se lo pide a su dueño por red.
func take_hit(amount: int, from_dir: Vector2 = Vector2.ZERO, power: float = 1.0, source: Node = null) -> bool:
	if puppet:
		Net.damage_player(peer_id, amount, from_dir, power)
		return true
	return hurt_from_net(amount, from_dir, power, source)

func hurt_from_net(amount: int, from_dir: Vector2 = Vector2.ZERO, power: float = 1.0, source: Node = null) -> bool:
	if health.current <= 0:
		return false
	if dodge_t > 0.0:                       # esquiva dentro de la ventana de invulnerabilidad = ¡perfecta!
		_perfect_dodge(source)
		return false
	if invuln > 0.0:
		return false
	health.take_damage(amount)
	# retroceso, aturdimiento corto y rotura del combo
	knock = Vector3(from_dir.x, 0.0, from_dir.y) * 260.0 * W.S * power
	stun_t = 0.2 + 0.08 * minf(power, 2.0)
	invuln = 0.7
	blink = 0.7
	attacking = false
	swing_t = 0.0
	combo_step = 0
	combo_t = 0.0
	buffer_t = 0.0
	chain = 0
	rage = maxf(rage - 12.0, 0.0)
	TimeFx.stop(0.07)
	combat_changed.emit(rage, chain, rage_t > 0.0)
	return true

func _perfect_dodge(source: Node) -> void:
	if punish_t > 0.0:
		return
	punish_t = 2.0
	dodge_cd = 0.0
	rage = minf(rage + 25.0, RAGE_MAX)
	TimeFx.slow(0.35, 0.6)
	Fx.float_text(get_parent(), global_position + Vector3(0, 2.0, 0), "¡Esquiva perfecta!", Color(0.5, 0.95, 1.0), 18)
	Fx.ring(get_parent(), global_position, Color(0.5, 0.95, 1.0, 0.95), 2.2, 0.45)
	Fx.light_flash(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.5, 0.95, 1.0), 2.6, 5.0, 0.4)
	Fx.punch(get_viewport().get_camera_3d(), 2.5)
	Sfx.play("levelup", -8.0, 1.6)
	combat_changed.emit(rage, chain, rage_t > 0.0)

func _total_max_health() -> int:
	return stats.max_health() + skills.health_bonus() + inventory.health_bonus()

func _on_level_up(new_level: int) -> void:
	health.set_max(_total_max_health(), true)
	Fx.float_text(get_parent(), global_position + Vector3(0, 1.9, 0), "¡Nivel %d!" % new_level, Color(1.0, 0.85, 0.3), 20)
	Fx.ring(get_parent(), global_position, Color(1.0, 0.9, 0.45, 0.9), 2.6, 0.7)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.4), 16)
	Fx.light_flash(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4), 3.0, 6.0, 0.7)
	sprite.pop = Vector2(-0.12, 0.2)

func _on_hurt(amount: int) -> void:
	Fx.flash(sprite, Color(3.0, 0.4, 0.4))
	sprite.hit_react(Vector2(0, -0.6))
	Fx.light_flash(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.25, 0.2), 1.6, 4.0, 0.3)
	Fx.shake(get_viewport().get_camera_3d(), 4.0, 0.25)
	Fx.float_text(get_parent(), global_position + Vector3(0, 1.7, 0), "-%d" % amount, Color(1.0, 0.35, 0.35))
	Sfx.play("hurt")

func _on_gear_changed() -> void:
	var diff := _total_max_health() - health.max_health
	health.set_max(_total_max_health(), false)
	if diff > 0:
		health.heal(diff)

func _physics_process(delta: float) -> void:
	if puppet:
		global_position = global_position.lerp(net_pos, 0.35)
		velocity = net_vel
		return
	invuln = maxf(invuln - delta, 0.0)
	dodge_cd = maxf(dodge_cd - delta, 0.0)
	stun_t = maxf(stun_t - delta, 0.0)
	buffer_t = maxf(buffer_t - delta, 0.0)
	combo_t = maxf(combo_t - delta, 0.0)
	punish_t = maxf(punish_t - delta, 0.0)
	combat_t += delta
	if combo_t <= 0.0 and not attacking:
		combo_step = 0
	_tick_meters(delta)
	var blocked := Net.is_paused() or health.current <= 0
	var dir := Vector2.ZERO if blocked or stun_t > 0.0 else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO and not attacking:
		facing = dir.normalized()
	var mult := skills.speed_multiplier() + inventory.speed_bonus()
	if rage_t > 0.0:
		mult *= 1.1
	var v2 := dir * speed * W.S * mult * (SWING_MOVE if attacking else 1.0)
	if dodge_t > 0.0:
		dodge_t -= delta
		v2 = dodge_dir * speed * W.S * DODGE_SPEED
		if dodge_t <= 0.0:
			sprite.modulate.a = 1.0
	if attacking:
		swing_t += delta
		var c: Dictionary = COMBO[combo_step_now()]
		if swing_t < c["hit"] + 0.05:      # pequeño avance con cada mandoble
			v2 += facing * c["step"] * speed * W.S * 2.0 * (1.0 - swing_t / (c["hit"] + 0.05))
	velocity = Vector3(v2.x, 0.0, v2.y) + knock
	knock = knock.move_toward(Vector3.ZERO, 1100.0 * W.S * delta)
	move_and_slide()
	if blink > 0.0:
		blink = maxf(blink - delta, 0.0)
		if dodge_t <= 0.0:
			sprite.modulate.a = 1.0 if blink <= 0.0 else (0.45 if int(blink * 20.0) % 2 == 0 else 1.0)
	if blocked:
		return
	if Input.is_action_just_pressed("dodge") and dodge_t <= 0.0 and dodge_cd <= 0.0 and stun_t <= 0.0:
		if attacking:                        # esquivar cancela el mandoble
			_end_swing(false)
		_dodge(dir)
	if dodge_t > 0.0:
		return
	if Input.is_action_just_pressed("attack") or (Input.is_action_pressed("attack") and buffer_t <= 0.0 and not attacking and combo_t > 0.0):
		buffer_t = BUFFER
	if buffer_t > 0.0 and stun_t <= 0.0:
		if not attacking:
			_attack()
		elif swing_t >= COMBO[combo_step_now()]["cancel"]:
			_end_swing(true)
			_attack()
	if attacking:
		_tick_swing()
	if Input.is_action_just_pressed("special"):
		_whirlwind()
	if Input.is_action_just_pressed("use_potion"):
		inventory.use("pocion_vida")

# El paso del combo que se está ejecutando (combo_step ya apunta al siguiente cuando termina).
var _cur_step := 0
func combo_step_now() -> int:
	return _cur_step

func _tick_meters(delta: float) -> void:
	if rage_t > 0.0:
		rage_t -= delta
		rage = rage_t / RAGE_TIME * RAGE_MAX
		if rage_t <= 0.0:
			rage = 0.0
			Fx.set_base(sprite, Color.WHITE)
			combat_changed.emit(rage, chain, false)
	elif combat_t > 4.0 and rage > 0.0:
		rage = maxf(rage - 6.0 * delta, 0.0)
	if chain > 0:
		chain_t -= delta
		if chain_t <= 0.0:
			chain = 0
			combat_changed.emit(rage, chain, rage_t > 0.0)

# Rodar: movimiento rápido en la dirección que pulsas (o hacia donde miras) con invulnerabilidad breve.
func _dodge(dir: Vector2) -> void:
	dodge_dir = dir.normalized() if dir != Vector2.ZERO else facing
	dodge_t = DODGE_TIME
	dodge_cd = DODGE_COOLDOWN
	invuln = maxf(invuln, DODGE_TIME + 0.08)
	sprite.modulate.a = 0.55
	sprite.pop = Vector2(0.18, -0.28)
	sprite.lunge(dodge_dir, 1.6)
	Fx.dust(get_parent(), global_position)
	Fx.ring(get_parent(), global_position, Color(0.75, 0.95, 1.0, 0.6), 1.1, 0.3)
	Sfx.play("swing", -9.0, 1.5)

# Punto del suelo (en píxeles de diseño) sobre el que está el cursor del ratón.
func _mouse_on_ground() -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return W.xz(global_position)
	var m := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(m)
	var dir := cam.project_ray_normal(m)
	if absf(dir.y) < 0.001:
		return W.xz(global_position)
	return W.xz(from + dir * (-from.y / dir.y))

func _damage() -> int:
	return stats.roll_damage() + skills.damage_bonus() + inventory.damage_bonus()

func _crit_chance() -> float:
	var c := 0.08 + 0.015 * float(stats.modifier("dex"))
	return c

# Calcula un golpe: daño base x multiplicador, bonificaciones de Furia / esquiva perfecta, crítico.
func _make_hit(mult: float, power: float, stun: float, poise: int, dir: Vector2) -> Dictionary:
	var m := mult
	if rage_t > 0.0:
		m *= 1.25
	var crit := randf() < _crit_chance()
	if punish_t > 0.0:
		m *= 1.6
		crit = true
	var amt := maxi(roundi(float(_damage()) * m), 1)
	if crit:
		amt *= 2
	return Combat.hit(amt, dir, power, stun, crit, poise)

func _attack() -> void:
	buffer_t = 0.0
	var aim := Controls.aim_direction(W.xz(global_position), _mouse_on_ground(), facing, get_tree().get_nodes_in_group("enemies"))
	var assist := 30.0 if Controls.aim_mode == "mouse" else 65.0
	facing = Combat.assist_dir(get_tree(), global_position, aim, 120.0, assist)
	_cur_step = combo_step
	var c: Dictionary = COMBO[_cur_step]
	attacking = true
	swing_t = 0.0
	swing_hit = false
	_hit_this_swing.clear()
	var speedup := 1.3 if rage_t > 0.0 else 1.0
	if speedup > 1.0:
		swing_t = c["dur"] * 0.2          # con Furia los mandobles empiezan "ya empezados"
	Sfx.play("swing", -6.0, (0.95 + 0.12 * _cur_step) * randf_range(0.96, 1.05))
	Fx.slash(get_parent(), global_position + W.to3(facing * c["reach"] * 0.8), facing, _cur_step)
	sprite.lunge(facing, 1.0 + 0.25 * _cur_step)
	Net.send_attack(facing, false, _cur_step)
	combat_t = 0.0
	combo_step = (combo_step + 1) % COMBO.size()
	combo_t = COMBO_WINDOW + c["dur"]

func _tick_swing() -> void:
	var c: Dictionary = COMBO[_cur_step]
	if not swing_hit and swing_t >= c["hit"]:
		swing_hit = true
		_resolve_swing(c)
	if swing_t >= c["dur"]:
		_end_swing(false)

func _end_swing(chaining: bool) -> void:
	attacking = false
	swing_t = 0.0
	if not chaining:
		combo_t = minf(combo_t, COMBO_WINDOW)

func _resolve_swing(c: Dictionary) -> void:
	var hits := Combat.in_arc(get_tree(), global_position, facing, c["reach"], c["arc"])
	var landed := 0
	var any_crit := false
	for e in hits:
		if e in _hit_this_swing:
			continue
		_hit_this_swing.append(e)
		var info := _make_hit(c["dmg"], c["knock"], c["stun"], c["poise"], facing)
		Net.hit_enemy(e, info)
		landed += 1
		any_crit = any_crit or info["crit"]
	if landed == 0:
		return
	chain += landed
	chain_t = 2.5
	combat_t = 0.0
	if rage_t <= 0.0:
		rage = minf(rage + 7.0 * landed, RAGE_MAX)
		if rage >= RAGE_MAX:
			_start_rage()
	var stop: float = c["stop"] * (1.6 if any_crit else 1.0)
	TimeFx.stop(stop)
	var cam := get_viewport().get_camera_3d()
	Fx.shake(cam, c["shake"] * (1.5 if any_crit else 1.0), 0.14, facing)
	Fx.punch(cam, 0.6 + c["knock"] * 0.4)
	sprite.pop = Vector2(-0.06, 0.1)
	combat_changed.emit(rage, chain, rage_t > 0.0)

# Llamado por el enemigo al morir (en este jugador).
func on_kill(_e: Node) -> void:
	if rage_t <= 0.0:
		rage = minf(rage + 15.0, RAGE_MAX)
		if rage >= RAGE_MAX:
			_start_rage()
	combat_changed.emit(rage, chain, rage_t > 0.0)

func _start_rage() -> void:
	rage = RAGE_MAX
	rage_t = RAGE_TIME
	Fx.set_base(sprite, Color(1.35, 0.75, 0.7))
	Fx.float_text(get_parent(), global_position + Vector3(0, 2.1, 0), "¡FURIA!", Color(1.0, 0.4, 0.3), 22)
	Fx.ring(get_parent(), global_position, Color(1.0, 0.35, 0.25, 0.95), 3.0, 0.5)
	Fx.light_flash(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.35, 0.25), 3.0, 6.0, 0.5)
	TimeFx.stop(0.1)
	Sfx.play("levelup", -5.0, 0.7)
	combat_changed.emit(rage, chain, true)

func _whirlwind() -> void:
	if skills.rank("torbellino") == 0 or not whirlwind_ready:
		return
	whirlwind_ready = false
	combat_t = 0.0
	Sfx.play("swing", -3.0, 0.7)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.4), 16)
	Fx.ring(get_parent(), global_position, Color(1.0, 0.95, 0.6, 0.9), whirlwind_radius * W.S, 0.35)
	Fx.light_flash(get_parent(), global_position + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.5), 2.5, 5.0, 0.3)
	sprite.lunge(Vector2.ZERO, 1.4)
	Net.send_attack(Vector2.ZERO, true)
	var n := 0
	for e in Combat.in_arc(get_tree(), global_position, facing, whirlwind_radius, 360.0):
		var d := (W.xz(e.global_position) - W.xz(global_position)).normalized()
		Net.hit_enemy(e, _make_hit(1.0, 1.6, 0.5, 2, d))
		n += 1
	if n > 0:
		TimeFx.stop(0.08)
		Fx.shake(get_viewport().get_camera_3d(), 4.0, 0.2)
		chain += n
		chain_t = 2.5
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(1, 1, 0.4), 0.08)
	tw.tween_property(sprite, "modulate", Color.WHITE if rage_t <= 0.0 else Color(1.35, 0.75, 0.7), 0.15)
	await get_tree().create_timer(whirlwind_cooldown).timeout
	whirlwind_ready = true

func _on_died() -> void:
	Sfx.play("die")
	if Net.active:
		_respawn()
	else:
		get_tree().call_deferred("reload_current_scene")

# En línea no se recarga el mundo: el jugador reaparece en el pueblo tras unos segundos.
func _respawn() -> void:
	sprite.modulate.a = 0.35
	Fx.float_text(get_parent(), global_position + Vector3(0, 1.8, 0), "Caíste...", Color(1, 0.5, 0.5), 18)
	await get_tree().create_timer(3.0).timeout
	if not Net.active:
		return
	health.current = health.max_health
	health.changed.emit(health.current, health.max_health)
	global_position = W.to3(Net.START_POS)
	invuln = 3.0
	sprite.modulate.a = 1.0
	Fx.ring(get_parent(), global_position, Color(0.6, 0.9, 1.0, 0.9), 2.0, 0.6)
