extends Enemy

# Guardián de la Mazmorra. Tres ataques que se eligen según la distancia y la fase:
#   1 EMBESTIDA  aviso + línea en el suelo, carga en recto (esquívala de lado)
#   2 PISOTÓN    aviso con círculo que se llena; onda de choque en un radio (sal del círculo o rueda al impactar)
#   3 LLUVIA     anillo de proyectiles (fase 2+), 12 y segunda oleada en fase 3
# Fases al 60 % y 30 % de vida: ruge, es más rápido y encadena más. Tiene "poise": acumular golpes lo aturde
# 1,6 s (¡castígalo!). Mientras ataca tiene armadura: no se interrumpe con golpes sueltos.

signal defeated

const ATK_CHARGE := 1
const ATK_SLAM := 2
const ATK_BARRAGE := 3
const SLAM_RADIUS_M := 4.2

var phase := 1
var atk := 0
var last_atk := 0
var wave2 := false

func _ready() -> void:
	super()
	poise_max = 14
	show_bar = false
	atk_cd = 1.0

func _phase_speed() -> float:
	return [1.0, 1.15, 1.3][phase - 1]

func _think(delta: float) -> void:
	st_t += delta
	poise = maxf(poise - delta * 0.7, 0.0)
	_check_phase()
	match state:
		S.CHASE:
			_boss_chase()
		S.WINDUP:
			_boss_windup()
		S.STRIKE:
			_boss_strike()
		S.RECOVER:
			velocity = Vector3.ZERO
			if st_t >= _recover_for(atk):
				Combat.release_token(self)
				state = S.CHASE
				st_t = 0.0
				atk_cd = [1.2, 0.9, 0.6][phase - 1] * randf_range(0.8, 1.2)
				_state_visuals(S.RECOVER, S.CHASE)
		S.STAGGER:
			velocity = Vector3.ZERO
			stagger_t -= delta
			if stagger_t <= 0.0:
				_set_tint(Color.WHITE)
				state = S.CHASE
				st_t = 0.0
				atk_cd = 0.5
		S.RETURN:
			state = S.CHASE

func _check_phase() -> void:
	var f := float(health.current) / float(maxi(health.max_health, 1))
	var np := 1 if f > 0.6 else (2 if f > 0.3 else 3)
	if np > phase:
		phase = np
		Combat.play_fx(get_parent(), 3, global_position, 5.0)
		Net.broadcast_fx(3, global_position, 5.0)
		Fx.float_text(get_parent(), global_position + Vector3(0, 2.6, 0),
			"¡Se enfurece!" if phase == 2 else "¡Furia final!", Color(1.0, 0.45, 0.9), 18)
		sprite.pop = Vector2(0.2, -0.3)
		atk_cd = 1.0

func _recover_for(a: int) -> float:
	match a:
		ATK_CHARGE:
			return 0.9
		ATK_SLAM:
			return 1.1
	return 0.8

func _boss_chase() -> void:
	var to := _flat_to_target()
	var d := to.length() / W.S
	var dir := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	facing = Vector2(dir.x, dir.z)
	var side := Vector3(-dir.z, 0.0, dir.x) * strafe_dir
	var v := dir if d > 110.0 else side * 0.5
	velocity = v * speed * W.S * _phase_speed()
	if atk_cd <= 0.0:
		_pick_attack(d)

func _pick_attack(d: float) -> void:
	var w := {ATK_CHARGE: 3.0, ATK_SLAM: 2.0, ATK_BARRAGE: 0.0}
	if d < 150.0:
		w[ATK_SLAM] = 4.5
		w[ATK_CHARGE] = 1.5
	elif d > 260.0:
		w[ATK_CHARGE] = 4.0
		w[ATK_SLAM] = 0.5
	if phase >= 2:
		w[ATK_BARRAGE] = 2.5 if d > 150.0 else 1.0
	if last_atk != 0:
		w[last_atk] = w[last_atk] * 0.3        # evita repetir el mismo ataque
	var total := 0.0
	for k in w:
		total += w[k]
	var r := randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			atk = k
			break
	_begin_windup()

func _windup_for(a: int) -> float:
	match a:
		ATK_CHARGE:
			return 0.6
		ATK_SLAM:
			return 0.95
	return 0.7

func _begin_windup() -> void:
	state = S.WINDUP
	st_t = 0.0
	locked = false
	wind_total = _windup_for(atk) * [1.0, 0.9, 0.8][phase - 1]
	_state_visuals(S.CHASE, S.WINDUP)
	Sfx.play("warn", -4.0, 0.7)
	if atk == ATK_SLAM:
		Combat.play_fx(get_parent(), 1, global_position, SLAM_RADIUS_M, wind_total)
		Net.broadcast_fx(1, global_position, SLAM_RADIUS_M, wind_total)

func _boss_windup() -> void:
	velocity = Vector3.ZERO
	var to := _flat_to_target()
	if atk == ATK_CHARGE:
		if not locked and st_t >= wind_total - 0.22:
			locked = true
			strike_dir = to.normalized() if to.length() > 0.01 else Vector3.FORWARD
			Fx.warn_line(get_parent(), global_position, Vector2(strike_dir.x, strike_dir.z),
				speed * 3.2 * 0.7 * W.S + 1.0, 1.6, 0.25)
		elif not locked:
			facing = Vector2(to.x, to.z).normalized()
	if st_t >= wind_total:
		state = S.STRIKE
		st_t = 0.0
		strike_done = false
		wave2 = false
		match atk:
			ATK_CHARGE:
				sprite.lunge(Vector2(strike_dir.x, strike_dir.z), 1.8)
				Sfx.play("charge", -3.0, 1.0)
			ATK_SLAM:
				_slam()
			ATK_BARRAGE:
				_barrage(0.0)
				Sfx.play("swing", -4.0, 0.6)

func _boss_strike() -> void:
	match atk:
		ATK_CHARGE:
			velocity = strike_dir * speed * (3.6 if phase == 3 else 3.2) * W.S
			if not strike_done and _dist_px(target) <= 52.0:
				strike_done = true
				if target.has_method("take_hit"):
					target.take_hit(touch_damage, Vector2(strike_dir.x, strike_dir.z), 1.8, self)
				Fx.shake(get_viewport().get_camera_3d(), 5.0, 0.2, Vector2(strike_dir.x, strike_dir.z))
			if st_t >= 0.7:
				_to_recover()
		ATK_SLAM:
			if st_t >= 0.05:
				_to_recover()
		ATK_BARRAGE:
			velocity = Vector3.ZERO
			if phase == 3 and not wave2 and st_t >= 0.45:
				wave2 = true
				_barrage(PI / 12.0)
			if st_t >= (0.5 if phase == 3 else 0.1):
				_to_recover()

func _to_recover() -> void:
	last_atk = atk
	state = S.RECOVER
	st_t = 0.0
	velocity = Vector3.ZERO
	_state_visuals(S.STRIKE, S.RECOVER)

func _slam() -> void:
	sprite.lunge(Vector2.ZERO, 1.8)
	Combat.play_fx(get_parent(), 2, global_position, SLAM_RADIUS_M)
	Net.broadcast_fx(2, global_position, SLAM_RADIUS_M)
	for t in Combat.targets(get_tree()):
		if _dist_px(t) <= SLAM_RADIUS_M / W.S and t.has_method("take_hit"):
			var d := Vector2(t.global_position.x - global_position.x, t.global_position.z - global_position.z).normalized()
			t.take_hit(touch_damage + 1, d, 2.0, self)

func _barrage(offset: float) -> void:
	var n := 12 if phase == 3 else 8
	var origin := global_position + Vector3(0, 0.0, 0)
	var col := Color(1.0, 0.45, 0.85)
	for i in n:
		var a := offset + TAU * float(i) / float(n)
		var dir := Vector2(cos(a), sin(a))
		Projectile.spawn(get_parent(), origin, dir, 190.0, touch_damage, col)
		Net.broadcast_projectile(origin, dir, 190.0, col)
	Fx.ring(get_parent(), origin, Color(1.0, 0.45, 0.85, 0.9), 2.0, 0.4)

# Armadura: los golpes sueltos no interrumpen un ataque; solo romper el poise aturde al jefe.
func _stagger(duration: float, broke: bool = false) -> void:
	if (state == S.WINDUP or state == S.STRIKE) and not broke:
		return
	if broke:
		duration = 1.6
	super(duration, broke)
	if broke:
		Sfx.play("levelup", -6.0, 0.5)
		Fx.ring(get_parent(), global_position, Color(0.6, 0.95, 1.0, 0.9), 2.5, 0.5)

func net_code() -> int:
	return state + 10 * atk

func finish_death() -> void:
	if not is_in_group("enemies"):
		return
	defeated.emit()
	Pickup.spawn(get_parent(), global_position, "hacha_guardian")
	super()
