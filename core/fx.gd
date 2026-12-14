class_name Fx

# Efectos visuales en 3D. Las posiciones son Vector3 (metros). Todo lo que se dibuja es un sprite 2D
# o un texto que mira a la cámara.
#
# RENDIMIENTO: los efectos de impacto se crean MUCHAS veces (cada golpe lanza chispas, número, luz, tajo...).
# Crear y destruir nodos en cada golpe provoca tirones, así que aquí se REUTILIZAN (pool): un efecto terminado
# se oculta y vuelve a la reserva en vez de liberarse. Las luces tienen además un tope de simultáneas.

const POOL_CAP := 48
const MAX_LIGHTS := 3

static var _icon: Texture2D
static var _additive_shader: Shader
static var _tex_cache := {}
static var _pools := {}          # tipo -> Array de nodos libres
static var _lights_busy := 0

# ------------------------------------------------------------------ utilidades
static func _tex() -> Texture2D:
	if _icon == null:
		_icon = load("res://icon.svg")
	return _icon

static func _t(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

# Material que suma luz (llamas, destellos). Cada llamada devuelve uno nuevo para poder teñirlo.
static func additive(texture: Texture2D, tint: Color = Color.WHITE) -> ShaderMaterial:
	if _additive_shader == null:
		_additive_shader = load("res://shaders/sprite_additive.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _additive_shader
	m.set_shader_parameter("tex", texture)
	m.set_shader_parameter("tint", tint)
	return m

static func _ok(parent: Node) -> bool:
	return parent != null and parent.is_inside_tree()

# Saca un nodo de la reserva (o lo crea con "maker") y lo cuelga de "parent".
static func _take(kind: String, parent: Node, maker: Callable) -> Node:
	var arr: Array = _pools.get(kind, [])
	var n: Node = null
	while not arr.is_empty():
		var c = arr.pop_back()
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			n = c
			break
	_pools[kind] = arr
	if n == null:
		n = maker.call()
	var old := n.get_parent()
	if old != parent:
		if old != null:
			old.remove_child(n)
		parent.add_child(n)
	n.set("visible", true)
	return n

static func _give(kind: String, n: Node) -> void:
	if not is_instance_valid(n):
		return
	n.set("visible", false)
	var arr: Array = _pools.get(kind, [])
	if arr.size() >= POOL_CAP:
		n.queue_free()
	else:
		arr.append(n)
	_pools[kind] = arr

static func _new_sprite() -> Sprite3D:
	var s := Sprite3D.new()
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s

# Deja un Sprite3D reciclado en un estado limpio.
static func _reset_sprite(s: Sprite3D, tex: Texture2D) -> void:
	s.texture = tex
	s.material_override = null
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	s.axis = Vector3.AXIS_Z
	s.no_depth_test = false
	s.pixel_size = 0.01
	s.scale = Vector3.ONE
	s.rotation = Vector3.ZERO
	s.modulate = Color.WHITE
	s.offset = Vector2.ZERO
	s.region_enabled = false

static func _new_label() -> Label3D:
	var l := Label3D.new()
	l.font_size = 64
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	l.render_priority = 20
	l.outline_render_priority = 19
	return l

static func _label(parent: Node, text: String, color: Color, size: int, outline: Color, outline_size: int) -> Label3D:
	var l: Label3D = _take("label", parent, _new_label)
	l.text = text
	l.pixel_size = size * 0.00039
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = outline_size
	l.scale = Vector3.ONE
	return l

# ------------------------------------------------------------------ tiempo
# Congela el juego una fracción de segundo al golpear (sensación de impacto). Ver core/time_fx.gd.
static func hitstop(_tree: SceneTree, duration: float = 0.05) -> void:
	TimeFx.stop(duration)

# ------------------------------------------------------------------ textos
static func float_text(parent: Node, pos: Vector3, text: String, color: Color, size: int = 16) -> void:
	if not _ok(parent):
		return
	var l := _label(parent, text, color, size, Color.BLACK, 10)
	l.global_position = pos
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 28.0 * W.S, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.3)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.45).set_delay(0.3)
	tw.chain().tween_callback(_give.bind("label", l))

# Número de daño. "crit" lo hace más grande, dorado y con un rebote mayor.
static func damage_number(parent: Node, pos: Vector3, amount: int, color: Color, crit: bool = false) -> void:
	if not _ok(parent):
		return
	var size := clampi(22 + amount * 2, 24, 44)
	var txt := str(amount)
	var outline := Color(0.25, 0.08, 0.02)
	if crit:
		size = clampi(size + 12, 36, 60)
		txt = "%d!" % amount
		color = Color(1.0, 0.82, 0.2)
		outline = Color(0.45, 0.1, 0.0)
	var l := _label(parent, txt, color, size, outline, 18)
	l.global_position = pos + Vector3(randf_range(-0.25, 0.25), 0.0, 0.0)
	l.scale = Vector3.ONE * 0.3
	var peak := 1.55 if crit else 1.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * peak, 0.08)
	tw.tween_property(l, "scale", Vector3.ONE, 0.08)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + (44.0 if crit else 34.0) * W.S, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(_give.bind("label", l))

# ------------------------------------------------------------------ color / destello de sprite
# Color "de reposo" de un sprite (el jefe lo cambia al avisar/embestir); flash vuelve a él.
static func set_base(sprite: Node, color: Color) -> void:
	sprite.set_meta("fx_base", color)
	sprite.modulate = color

static func flash(sprite: Node, color: Color = Color(3, 3, 3)) -> void:
	if sprite == null or not sprite.is_inside_tree():
		return
	if not sprite.has_meta("fx_base"):
		sprite.set_meta("fx_base", sprite.modulate)
	var base: Color = sprite.get_meta("fx_base")
	if sprite.has_meta("fx_tween"):
		var old = sprite.get_meta("fx_tween")
		if old is Tween and old.is_valid():
			old.kill()
	sprite.modulate = color
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "modulate", base, 0.14)
	sprite.set_meta("fx_tween", tw)

# ------------------------------------------------------------------ cámara
# strength en píxeles de diseño. "dir" (plano del suelo) hace que el golpe empuje la cámara hacia ese lado.
static func shake(cam: Camera3D, strength: float, duration: float, dir: Vector2 = Vector2.ZERO) -> void:
	if cam == null or not cam.is_inside_tree() or not GameSettings.effects:
		return
	var rig := cam.get_parent()
	if rig != null and rig.has_method("add_shake"):
		rig.add_shake(strength, duration, dir)

# Pequeño "zoom" de cámara (golpes fuertes, esquiva perfecta).
static func punch(cam: Camera3D, degrees: float) -> void:
	if cam == null or not cam.is_inside_tree() or not GameSettings.effects:
		return
	var rig := cam.get_parent()
	if rig != null and rig.has_method("add_punch"):
		rig.add_punch(degrees)

# ------------------------------------------------------------------ partículas
# Chispas que salen despedidas. Con "dir" salen en abanico hacia ese lado (impactos); sin él, en todas direcciones.
# Un solo Tween mueve todas las chispas (en vez de uno por chispa).
static func burst(parent: Node, pos: Vector3, color: Color, count: int = 8, dir: Vector2 = Vector2.ZERO) -> void:
	if not _ok(parent):
		return
	if not GameSettings.effects:
		count = maxi(count / 2, 1)
	var sprites: Array = []
	var starts: Array = []
	var ends: Array = []
	var base_ang := dir.angle() if dir != Vector2.ZERO else 0.0
	for i in count:
		var s: Sprite3D = _take("spark", parent, _new_sprite)
		_reset_sprite(s, _tex())
		s.pixel_size = 0.05 * W.S
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.no_depth_test = true
		s.modulate = color
		s.global_position = pos
		var a := base_ang + randf_range(-1.1, 1.1) if dir != Vector2.ZERO else randf() * TAU
		var d := randf_range(18.0, 40.0) * W.S * (1.4 if dir != Vector2.ZERO else 1.0)
		sprites.append(s)
		starts.append(s.position)
		ends.append(s.position + Vector3(cos(a) * d, randf_range(0.0, 0.5), sin(a) * d))
	var tw: Tween = (sprites[0] as Node).create_tween()
	tw.tween_method(func(k: float):
			for j in sprites.size():
				var sp: Sprite3D = sprites[j]
				if is_instance_valid(sp):
					sp.position = (starts[j] as Vector3).lerp(ends[j], 1.0 - (1.0 - k) * (1.0 - k))
					sp.modulate.a = color.a * (1.0 - k),
		0.0, 1.0, 0.35)
	tw.tween_callback(func():
		for sp in sprites:
			_give("spark", sp))

# Destello del tajo: media luna plana sobre el suelo que crece y se desvanece, orientada hacia el golpe.
# step: 0 = tajo normal, 1 = tajo de vuelta (espejado), 2 = remate (más grande y brillante).
static func slash(parent: Node, pos: Vector3, dir: Vector2, step: int = 0) -> void:
	if not _ok(parent):
		return
	var s: Sprite3D = _take("slash", parent, _new_sprite)
	_reset_sprite(s, _t("res://assets/fx/slash.png"))
	s.pixel_size = 0.018
	s.axis = Vector3.AXIS_Y
	s.no_depth_test = true
	var big := 1.35 if step == 2 else 1.0
	s.modulate = Color(1.0, 0.9, 0.55, 1.0) if step == 2 else Color(1, 0.97, 0.85, 0.95)
	var flip := -1.0 if step == 1 else 1.0
	s.scale = Vector3(0.55 * big, 0.55 * big * flip, 1.0)
	s.global_position = pos + Vector3(0.0, 0.4, 0.0) - Vector3(dir.x, 0.0, dir.y) * 0.35
	s.rotation.y = -dir.angle()
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3(1.25 * big, 1.1 * big * flip, 1.0), 0.16 if step < 2 else 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.16).set_delay(0.04 if step < 2 else 0.1)
	tw.chain().tween_callback(_give.bind("slash", s))

# Estrella de impacto: destello corto en el punto del golpe (más grande en golpes críticos / remates).
static func impact(parent: Node, pos: Vector3, dir: Vector2, color: Color = Color(1.0, 0.92, 0.6), power: float = 1.0) -> void:
	if not _ok(parent):
		return
	var s: Sprite3D = _take("impact", parent, _new_sprite)
	_reset_sprite(s, _t("res://assets/fx/glow.png"))
	s.pixel_size = 1.0 / 256.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.material_override = null
	s.modulate = Color(color.r, color.g, color.b, 0.95)
	s.global_position = pos
	s.scale = Vector3.ONE * 0.4 * power
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * 1.5 * power, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(_give.bind("impact", s))
	burst(parent, pos, color, int(4.0 + 3.0 * power), dir)

# Destello de luz puntual que se apaga solo. Hay un tope de luces a la vez (las luces dinámicas son caras).
static func light_flash(parent: Node, pos: Vector3, color: Color, energy: float = 2.0, range_m: float = 4.0, dur: float = 0.22) -> void:
	if not _ok(parent) or not GameSettings.effects or _lights_busy >= MAX_LIGHTS:
		return
	var l: OmniLight3D = _take("light", parent, func():
		var n := OmniLight3D.new()
		n.shadow_enabled = false
		return n)
	_lights_busy += 1
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_lights_busy = maxi(_lights_busy - 1, 0)
		_give("light", l))

static func _ring_scale(radius_m: float) -> float:
	return radius_m / (128.0 * 0.02) * 2.0

# Anillo de energía plano que se expande (subir de nivel, torbellino, ondas de choque).
static func ring(parent: Node, pos: Vector3, color: Color, radius_m: float = 2.0, dur: float = 0.5) -> void:
	if not _ok(parent):
		return
	var s: Sprite3D = _take("ring", parent, _new_sprite)
	_reset_sprite(s, _t("res://assets/fx/ring.png"))
	s.axis = Vector3.AXIS_Y
	s.no_depth_test = true
	s.pixel_size = 0.02
	s.modulate = color
	s.scale = Vector3.ONE * 0.2
	s.global_position = Vector3(pos.x, 0.12, pos.z)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * _ring_scale(radius_m), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, dur * 0.6).set_delay(dur * 0.4)
	tw.chain().tween_callback(_give.bind("ring", s))

# Aviso de ataque de área: aro fijo + círculo que se va llenando. El daño llega cuando se completa.
static func warn_circle(parent: Node, pos: Vector3, radius_m: float, dur: float, color: Color = Color(1.0, 0.25, 0.2)) -> void:
	if not _ok(parent):
		return
	var ringsp: Sprite3D = _take("warn_ring", parent, _new_sprite)
	_reset_sprite(ringsp, _t("res://assets/fx/ring.png"))
	ringsp.axis = Vector3.AXIS_Y
	ringsp.no_depth_test = true
	ringsp.pixel_size = 0.02
	ringsp.scale = Vector3.ONE * _ring_scale(radius_m)
	ringsp.modulate = Color(color.r, color.g, color.b, 0.9)
	ringsp.global_position = Vector3(pos.x, 0.1, pos.z)
	var disc: Sprite3D = _take("warn_disc", parent, _new_sprite)
	_reset_sprite(disc, _t("res://assets/fx/glow.png"))
	disc.axis = Vector3.AXIS_Y
	disc.no_depth_test = true
	disc.pixel_size = 1.0 / 256.0
	disc.modulate = Color(color.r, color.g, color.b, 0.0)
	disc.scale = Vector3.ONE * 0.1
	disc.global_position = Vector3(pos.x, 0.09, pos.z)
	var tw := disc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(disc, "scale", Vector3.ONE * radius_m * 2.0, dur)
	tw.tween_property(disc, "modulate:a", 0.55, dur)
	tw.chain().tween_callback(func():
		_give("warn_disc", disc)
		_give("warn_ring", ringsp))

# Línea de aviso sobre el suelo (trayectoria de una embestida o de un disparo).
static func warn_line(parent: Node, pos: Vector3, dir: Vector2, length_m: float, width_m: float, dur: float, color: Color = Color(1.0, 0.3, 0.25)) -> void:
	if not _ok(parent):
		return
	var s: Sprite3D = _take("warn_line", parent, _new_sprite)
	_reset_sprite(s, _t("res://assets/fx/glow.png"))
	s.axis = Vector3.AXIS_Y
	s.no_depth_test = true
	s.pixel_size = 1.0 / 256.0
	s.modulate = Color(color.r, color.g, color.b, 0.0)
	s.scale = Vector3(length_m, width_m, 1.0)
	s.global_position = Vector3(pos.x + dir.x * length_m * 0.5, 0.1, pos.z + dir.y * length_m * 0.5)
	s.rotation.y = -dir.angle()
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.5, dur * 0.3)
	tw.tween_property(s, "modulate:a", 0.0, dur * 0.7)
	tw.tween_callback(_give.bind("warn_line", s))

# Nubecita de polvo al caminar.
static func dust(parent: Node, pos: Vector3) -> void:
	if not _ok(parent):
		return
	var s: Sprite3D = _take("dust", parent, _new_sprite)
	_reset_sprite(s, _t("res://assets/fx/glow.png"))
	s.pixel_size = 0.5 / 256.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.modulate = Color(0.85, 0.78, 0.62, 0.38)
	s.scale = Vector3.ONE * 0.5
	s.global_position = Vector3(pos.x + randf_range(-0.1, 0.1), 0.12, pos.z + 0.1)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * 1.1, 0.4)
	tw.tween_property(s, "position:y", s.position.y + 0.22, 0.4)
	tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(_give.bind("dust", s))

# Sombra suave sobre el suelo (para árboles, rocas, casas...). width/depth en metros.
static func contact_shadow(parent: Node, width: float, depth: float, alpha: float = 0.34) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _t("res://assets/fx/glow.png")
	s.axis = Vector3.AXIS_Y
	s.shaded = false
	s.pixel_size = 1.0 / 256.0
	s.scale = Vector3(width, depth, 1.0)
	s.modulate = Color(0.02, 0.05, 0.06, alpha)
	s.position = Vector3(0.0, 0.045, 0.0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(s)
	return s
