class_name Atmosphere
extends Node

# Ambiente: ciclo de día y noche (sol que se mueve y cambia de color) en el exterior, luz por zona,
# niebla, sombras de nubes sobre el suelo, linterna del jugador, partículas flotantes y post-proceso.
# Se activa con set_zone("village"/"forest"/"dungeon"/"boss").

const ZONES := {
	"village": {"tint": Color(1.0, 0.97, 0.88), "lantern": 0.0, "clouds": 0.30, "motes": "pollen",
		"outdoor": 1.0, "fog": Color(0.75, 0.85, 0.9), "fog_d": 0.011},
	"forest": {"tint": Color(0.80, 0.93, 0.86), "lantern": 0.12, "clouds": 0.22, "motes": "fireflies",
		"outdoor": 1.0, "fog": Color(0.45, 0.62, 0.55), "fog_d": 0.013},
	"dungeon": {"tint": Color(0.34, 0.37, 0.58), "lantern": 0.7, "clouds": 0.0, "motes": "dust",
		"outdoor": 0.0, "fog": Color(0.12, 0.14, 0.30), "fog_d": 0.026},
	"boss": {"tint": Color(0.46, 0.28, 0.33), "lantern": 0.7, "clouds": 0.0, "motes": "embers",
		"outdoor": 0.0, "fog": Color(0.28, 0.1, 0.14), "fog_d": 0.022},
}

const AMBIENT := 0.6
const SUN := 0.4
const DAY_LENGTH := 420.0    # segundos que dura un día completo

# Claves del ciclo: [hora, color del sol, energía del sol, color ambiente, energía ambiente]
const DAY_KEYS := [
	[0.00, Color(0.40, 0.50, 0.95), 0.16, Color(0.30, 0.38, 0.70), 0.42],
	[0.20, Color(0.55, 0.55, 0.90), 0.18, Color(0.40, 0.42, 0.72), 0.44],
	[0.27, Color(1.00, 0.62, 0.42), 0.32, Color(0.85, 0.62, 0.62), 0.50],
	[0.36, Color(1.00, 0.92, 0.76), 0.42, Color(0.95, 0.92, 0.88), 0.58],
	[0.50, Color(1.00, 0.98, 0.92), 0.45, Color(1.00, 1.00, 1.00), 0.60],
	[0.66, Color(1.00, 0.90, 0.68), 0.42, Color(1.00, 0.94, 0.86), 0.58],
	[0.75, Color(1.00, 0.58, 0.36), 0.32, Color(0.92, 0.62, 0.56), 0.50],
	[0.83, Color(0.72, 0.45, 0.70), 0.22, Color(0.52, 0.42, 0.72), 0.45],
	[0.92, Color(0.42, 0.50, 0.95), 0.16, Color(0.32, 0.40, 0.72), 0.42],
	[1.00, Color(0.40, 0.50, 0.95), 0.16, Color(0.30, 0.38, 0.70), 0.42],
]

var env: Environment
var sun: DirectionalLight3D
var lantern: OmniLight3D
var layer: CanvasLayer
var motes := {}
var zone := ""
var tween: Tween
var cloud_alpha := 0.3
var screen := Vector2(1152, 648)
var player: Node3D
var zone_tint := Color(1.0, 0.97, 0.88)
var lantern_base := 0.0
var outdoor := 1.0           # 1 = exterior (sigue el ciclo del día), 0 = interior (luz fija)
var day := 0.36              # 0 medianoche · 0.25 amanecer · 0.5 mediodía · 0.75 atardecer
var night := 0.0             # 0 = de día, 1 = noche cerrada
var shadows: Array = []      # sombras de nubes sobre el suelo
var shadow_data: Array = []
var sky_motes := ""
var sky_mat: ProceduralSkyMaterial

func setup(world: Node3D, player_node: Node3D) -> void:
	player = player_node
	var tint: Color = ZONES["village"]["tint"]
	env = Environment.new()
	# Cielo con horizonte (la cámara está inclinada y se ve el fondo): se tiñe con la niebla y la hora del día.
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 6.0
	sky_mat.sky_curve = 0.18
	sky_mat.ground_curve = 0.05
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = 0.85
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = tint
	env.ambient_light_energy = AMBIENT
	env.fog_enabled = true
	env.fog_light_color = ZONES["village"]["fog"]
	env.fog_density = ZONES["village"]["fog_d"]
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	# Sol: llega desde el lado de la cámara, así los sprites (que miran a la cámara) quedan iluminados.
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, 22.0, 0.0)
	sun.light_color = tint
	sun.light_energy = SUN
	sun.shadow_enabled = GameSettings.effects
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	world.add_child(sun)

	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.86, 0.62)
	lantern.light_energy = 0.0
	lantern.omni_range = 6.5
	lantern.omni_attenuation = 1.2
	lantern.position = Vector3(0, 1.2, 0.3)
	player.add_child(lantern)

	layer = CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_build_clouds(world)
	_build_motes()
	var post := PostFx.new()
	add_child(post)

# Sombras de nubes que cruzan el suelo (se ven mejor que nubes pegadas a la pantalla en un mundo 3D).
func _build_clouds(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 7:
		var sp := Sprite3D.new()
		sp.texture = load("res://assets/fx/cloud_%d.png" % (i % 3))
		sp.axis = Vector3.AXIS_Y
		sp.shaded = false
		sp.pixel_size = rng.randf_range(11.0, 20.0) / 512.0
		sp.modulate = Color(0.02, 0.05, 0.1, 0.0)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.position = Vector3(0, 0.07, 0)
		world.add_child(sp)
		shadows.append(sp)
		shadow_data.append({"x": rng.randf_range(0.0, 48.0), "z": rng.randf_range(10.0, 40.0),
			"speed": rng.randf_range(0.5, 1.1), "alpha": rng.randf_range(0.6, 1.0)})

func _gradient(points: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for p in points:
		offs.append(p[0])
		cols.append(p[1])
	g.offsets = offs
	g.colors = cols
	return g

func _make_motes(key: String, amount: int, life: float, vmin: float, vmax: float, smin: float, smax: float,
		color: Color, grav: Vector2, ramp: Gradient) -> void:
	var p := CPUParticles2D.new()
	p.texture = load("res://assets/fx/glow.png")
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = grav
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.color = color
	p.color_ramp = ramp
	p.emitting = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	layer.add_child(p)
	motes[key] = p

func _build_motes() -> void:
	var soft := _gradient([[0.0, Color(1, 1, 1, 0)], [0.2, Color(1, 1, 1, 1)], [0.8, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
	var fade := _gradient([[0.0, Color(1, 1, 1, 0)], [0.1, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
	_make_motes("pollen", 26, 9.0, 4.0, 12.0, 0.012, 0.028, Color(1.0, 0.97, 0.78, 0.55), Vector2(4, 0), soft)
	_make_motes("fireflies", 30, 6.0, 8.0, 22.0, 0.035, 0.06, Color(1.0, 0.95, 0.45, 0.95), Vector2.ZERO, soft)
	_make_motes("dust", 44, 8.0, 3.0, 10.0, 0.012, 0.026, Color(0.78, 0.80, 1.0, 0.40), Vector2.ZERO, soft)
	_make_motes("embers", 38, 3.6, 10.0, 28.0, 0.018, 0.036, Color(1.0, 0.52, 0.2, 0.95), Vector2(0, -26), fade)

func set_zone(key: String) -> void:
	if key == zone or not ZONES.has(key):
		return
	zone = key
	var z: Dictionary = ZONES[key]
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween().set_parallel(true)
	tween.tween_property(self, "zone_tint", z["tint"], 1.2)
	tween.tween_property(self, "lantern_base", z["lantern"] * 3.0, 1.2)
	tween.tween_property(self, "outdoor", z["outdoor"], 1.2)
	tween.tween_property(self, "cloud_alpha", z["clouds"], 1.5)
	tween.tween_property(env, "fog_light_color", z["fog"], 1.5)
	tween.tween_property(env, "fog_density", z["fog_d"], 1.5)
	_update_motes()

# Partículas según la zona y la hora: de día polen en el pueblo, de noche luciérnagas.
func _update_motes() -> void:
	if not ZONES.has(zone):
		return
	var want: String = ZONES[zone]["motes"]
	if zone == "village" and night > 0.5:
		want = "fireflies"
	if want == sky_motes:
		return
	sky_motes = want
	for k in motes:
		motes[k].emitting = (k == want)

func _lerp_keys(t: float) -> Array:
	for i in range(DAY_KEYS.size() - 1):
		var k0: Array = DAY_KEYS[i]
		var k1: Array = DAY_KEYS[i + 1]
		if t >= k0[0] and t <= k1[0]:
			var u: float = (t - k0[0]) / maxf(k1[0] - k0[0], 0.0001)
			u = u * u * (3.0 - 2.0 * u)
			return [k0[1].lerp(k1[1], u), lerpf(k0[2], k1[2], u), k0[3].lerp(k1[3], u), lerpf(k0[4], k1[4], u)]
	return [DAY_KEYS[0][1], DAY_KEYS[0][2], DAY_KEYS[0][3], DAY_KEYS[0][4]]

# Aplica la luz final: color de la zona x ciclo del día (solo en exteriores).
func _apply_light() -> void:
	var k := _lerp_keys(day)
	var sun_col: Color = Color.WHITE.lerp(k[0], outdoor)
	var amb_col: Color = Color.WHITE.lerp(k[2], outdoor)
	sun.light_color = zone_tint * sun_col
	env.ambient_light_color = zone_tint * amb_col
	sun.light_energy = lerpf(SUN, k[1], outdoor)
	env.ambient_light_energy = lerpf(AMBIENT, k[3], outdoor)
	# El sol recorre el cielo: sale por un lado, sube y se pone; de noche queda bajo y azul (luna).
	var t := clampf((day - 0.22) / 0.56, 0.0, 1.0)
	var elev := 12.0 + 50.0 * sin(t * PI)
	var yaw := lerpf(65.0, -65.0, t)
	sun.rotation_degrees = Vector3(-lerpf(58.0, elev, outdoor), lerpf(22.0, yaw, outdoor), 0.0)
	night = clampf((0.3 - k[1]) / 0.14, 0.0, 1.0) * outdoor
	env.fog_light_energy = lerpf(1.0, 0.22, night)
	var hz: Color = env.fog_light_color * env.fog_light_energy
	var top_day := Color(0.22, 0.52, 0.95).lerp(Color(0.12, 0.1, 0.18), 1.0 - outdoor)
	var top: Color = top_day.lerp(Color(0.015, 0.025, 0.09), night)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hz
	sky_mat.ground_horizon_color = hz
	sky_mat.ground_bottom_color = hz.darkened(0.25)
	sky_mat.sun_angle_max = lerpf(6.0, 0.0, 1.0 - outdoor)
	lantern.light_energy = lantern_base + night * 2.4

func _process(delta: float) -> void:
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	if size != screen:
		screen = size
	for k in motes:
		var p: CPUParticles2D = motes[k]
		p.position = screen / 2.0
		p.emission_rect_extents = screen / 2.0
	sun.shadow_enabled = GameSettings.effects
	day = fposmod(day + delta / DAY_LENGTH, 1.0)
	_apply_light()
	_update_motes()
	for i in shadows.size():
		var d: Dictionary = shadow_data[i]
		d["x"] = d["x"] + d["speed"] * delta
		if d["x"] > 62.0:
			d["x"] = -14.0
		var sp: Sprite3D = shadows[i]
		sp.position.x = d["x"]
		sp.position.z = d["z"]
		sp.modulate.a = cloud_alpha * d["alpha"] * 0.75 * clampf(1.0 - night * 0.7, 0.0, 1.0)
