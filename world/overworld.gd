extends Node3D

const BOUNDS := Rect2(100, 300, 2200, 1000)
const WALL := 24.0
const DOOR_Y := 740.0
const DOOR_H := 120.0

# De izquierda a derecha: pueblo, bosque, mazmorra y cámara del jefe.
const ZONES := [
	{"name": "Pueblo de Albor", "rect": Rect2(100, 300, 600, 1000), "color": Color(0.42, 0.58, 0.34)},
	{"name": "Bosque Susurrante", "rect": Rect2(700, 300, 900, 1000), "color": Color(0.16, 0.36, 0.2)},
	{"name": "Mazmorra del Guardián", "rect": Rect2(1600, 300, 400, 1000), "color": Color(0.2, 0.19, 0.27)},
	{"name": "Cámara del Guardián", "rect": Rect2(2000, 300, 300, 1000), "color": Color(0.3, 0.14, 0.17)},
]

const ZONE_MUSIC := {
	"Pueblo de Albor": "village",
	"Bosque Susurrante": "forest",
	"Mazmorra del Guardián": "dungeon",
	"Cámara del Guardián": "boss",
}

const FOREST_ENEMY := {"hp": 8, "speed": 60.0, "damage": 1, "xp": 20, "detect": 200.0,
	"sheet": "res://assets/sprites/goblin.png", "kind": "goblin"}
const DUNGEON_ENEMY := {"hp": 14, "speed": 70.0, "damage": 2, "xp": 35, "detect": 230.0,
	"sheet": "res://assets/sprites/wraith.png", "kind": "wraith"}
const BOSS := {"hp": 60, "speed": 55.0, "damage": 3, "xp": 250, "detect": 600.0,
	"sheet": "res://assets/sprites/guardian.png", "kind": "guardian"}

var player: Node3D
var current_zone := ""
var victory_shown := false
var zone_label: Label
var banner: Label
var zone_tween: Tween
var enemy_positions: Array[Vector2] = []
var music: MusicPlayer
var atmos: Atmosphere
var rig: CamRig
var stone: StandardMaterial3D
var water_zones: Array = []   # polígonos inflados: nada se coloca cerca del agua

func _ready() -> void:
	Controls.setup()
	GameSettings.load_settings()
	Sfx.warmup()
	player = $Player
	Net.world = self
	if not Net.host_left.is_connected(_on_host_left):
		Net.host_left.connect(_on_host_left)
	music = MusicPlayer.new()
	add_child(music)
	atmos = Atmosphere.new()
	add_child(atmos)
	move_child(atmos, 0)   # antes que el jugador: el post-proceso no toca la interfaz
	atmos.setup(self, player)
	_build_ground()
	_build_sea()
	_build_water()
	_build_walls()
	_spawn_enemies()
	_spawn_npcs()
	_build_trees()
	_build_props()
	_setup_camera()
	_build_labels()
	add_child(PauseMenu.new())
	add_child(TouchControls.new())
	if not GameSettings.tutorial_done:
		add_child(Tutorial.new())
	if GameState.menu_enabled and not GameState.menu_shown:
		GameState.menu_shown = true
		add_child(MainMenu.new())
	_update_zone()

func _process(_delta: float) -> void:
	_update_zone()

func _on_host_left() -> void:
	Net.leave()
	GameState.menu_shown = false
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")

# ---------- terreno ----------

const CHUNK := 9.0   # el suelo se parte en losas para que cada una reciba pocas luces (antorchas)

func _build_ground() -> void:
	var tex := load("res://assets/world/ground.png") as Texture2D
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var origin := W.to3(LayoutData.ORIGIN)
	var size := Vector2(tex.get_width(), tex.get_height()) / LayoutData.K * W.S
	var nx := int(ceil(size.x / CHUNK))
	var nz := int(ceil(size.y / CHUNK))
	for ix in nx:
		for iz in nz:
			var x0 := ix * CHUNK
			var z0 := iz * CHUNK
			var x1 := minf(x0 + CHUNK, size.x)
			var z1 := minf(z0 + CHUNK, size.y)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pts := [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]
			for i in [0, 1, 2, 0, 2, 3]:
				var q: Vector2 = pts[i]
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(q.x / size.x, q.y / size.y))
				st.add_vertex(Vector3(origin.x + q.x, 0.0, origin.z + q.y))
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

# Mar infinito alrededor del mapa: al inclinar la cámara se ve el horizonte y no debe haber vacío.
func _build_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(900.0, 900.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.5, 0.62)
	m.roughness = 1.0
	m.metallic_specular = 0.0
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position = Vector3(BOUNDS.get_center().x * W.S, -0.2, BOUNDS.get_center().y * W.S)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var glint := MeshInstance3D.new()
	glint.mesh = plane
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	glint.material_override = wm
	glint.position = mi.position + Vector3(0, 0.02, 0)
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glint)

func _build_water() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	for arr in LayoutData.WATER:
		var poly := PackedVector2Array()
		for p in arr:
			poly.append(Vector2(p[0], p[1]))
		var inflated := Geometry2D.offset_polygon(poly, 34.0)
		water_zones.append(inflated[0] if inflated.size() > 0 else poly)
		var shrunk := Geometry2D.offset_polygon(poly, -3.0)
		var inner: PackedVector2Array = shrunk[0] if shrunk.size() > 0 else poly
		# Colisión: el polígono (en metros, plano XZ) se extruye girando el nodo 90° sobre X.
		var meters := PackedVector2Array()
		for p in inner:
			meters.append(p * W.S)
		var body := StaticBody3D.new()
		body.rotation.x = PI / 2.0
		var col := CollisionPolygon3D.new()
		col.polygon = meters
		col.depth = 4.0
		body.add_child(col)
		add_child(body)
		# Brillo animado sobre el agua.
		var idx := Geometry2D.triangulate_polygon(inner)
		if idx.is_empty():
			continue
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		for p in inner:
			verts.append(Vector3(p.x * W.S, 0.05, p.y * W.S))
			norms.append(Vector3.UP)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _in_water(p: Vector2) -> bool:
	for z in water_zones:
		if Geometry2D.is_point_in_polygon(p, z):
			return true
	return false

func _stone() -> StandardMaterial3D:
	if stone == null:
		stone = StandardMaterial3D.new()
		stone.albedo_color = Color(0.62, 0.6, 0.64)
		stone.roughness = 1.0
		stone.metallic_specular = 0.0
	return stone

# Muro con colisión; si height > 0 también se dibuja como bloque de piedra en 3D.
func _wall(rect: Rect2, height: float = 0.0) -> StaticBody3D:
	var h := maxf(height, 3.0)
	var body := StaticBody3D.new()
	body.position = W.to3(rect.get_center())
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(rect.size.x * W.S, h, rect.size.y * W.S)
	shape.shape = bs
	shape.position = Vector3(0, h / 2.0, 0)
	body.add_child(shape)
	if height > 0.0:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rect.size.x * W.S, height, rect.size.y * W.S)
		mi.mesh = bm
		mi.material_override = _stone()
		mi.position = Vector3(0, height / 2.0, 0)
		body.add_child(mi)
	add_child(body)
	return body

# Casa: el cuerpo es un muro invisible y se dibuja la casa como tarjeta 2D (más alta que su colisión).
func _house(rect: Rect2) -> void:
	var body := _wall(rect)
	var made := Prop25D.make_sprite("res://assets/props/house.png", 0.0, false)
	var sprite: Sprite3D = made[0]
	sprite.position = Vector3(0.0, 0.0, rect.size.y / 2.0 * W.S)
	body.add_child(sprite)
	var hs := Fx.contact_shadow(body, rect.size.x * W.S * 1.1, rect.size.y * W.S * 1.2, 0.3)
	hs.position.z = rect.size.y * 0.25 * W.S

func _build_walls() -> void:
	var b := BOUNDS
	var tall := 1.8
	_wall(Rect2(b.position.x - WALL, b.position.y - WALL, b.size.x + 2 * WALL, WALL), tall)
	_wall(Rect2(b.position.x - WALL, b.end.y, b.size.x + 2 * WALL, WALL), tall)
	_wall(Rect2(b.position.x - WALL, b.position.y, WALL, b.size.y), tall)
	_wall(Rect2(b.end.x, b.position.y, WALL, b.size.y), tall)
	# Puerta de la mazmorra (x=1600) y de la cámara del jefe (x=2000), con hueco central.
	for x in [1600.0, 2000.0]:
		_wall(Rect2(x - WALL / 2.0, b.position.y, WALL, DOOR_Y - b.position.y), 2.8)
		_wall(Rect2(x - WALL / 2.0, DOOR_Y + DOOR_H, WALL, b.end.y - DOOR_Y - DOOR_H), 2.8)
	# Dos casas en el pueblo.
	_house(Rect2(220, 420, 140, 100))
	_house(Rect2(480, 1000, 140, 100))

# ---------- personajes ----------

const CAPITANA_POS := Vector2(1545, 930)
const MERCADER_POS := Vector2(430, 740)

func _spawn_npcs() -> void:
	var cap := Npc.new()
	cap.name = "Capitana"
	cap.npc_name = "Capitana Brisa"
	cap.quest_id = "espectros"
	cap.tint = Color(0.7, 0.85, 1.25)
	cap.position = W.to3(CAPITANA_POS)
	add_child(cap)
	var tom := Npc.new()
	tom.name = "Mercader"
	tom.npc_name = "Mercader Tomás"
	tom.quest_id = "cazador_goblins"
	tom.tint = Color(1.3, 0.95, 0.6)
	tom.shop = true
	tom.stock = ["pocion_vida", "espada_acero", "cota_cuero", "botas_viento"]
	tom.position = W.to3(MERCADER_POS)
	add_child(tom)

# ---------- enemigos ----------

func _spawn(scene: PackedScene, node_name: String, pos: Vector2, cfg: Dictionary):
	var e = scene.instantiate()
	e.name = node_name
	e.position = W.to3(pos)
	e.get_node("Health").max_health = cfg["hp"]
	e.speed = cfg["speed"]
	e.touch_damage = cfg["damage"]
	e.xp_reward = cfg["xp"]
	e.detect_range = cfg["detect"]
	e.kind = cfg["kind"]
	if cfg.has("archetype"):
		e.archetype = cfg["archetype"]
		e.attack_cooldown = cfg.get("cooldown", e.attack_cooldown)
		e.windup = cfg.get("windup", e.windup)
	(e.get_node("Sprite3D") as Sprite3D).texture = load(cfg["sheet"])
	add_child(e)
	enemy_positions.append(pos)
	return e

func _spawn_enemies() -> void:
	var enemy_scene: PackedScene = load("res://combat/enemy.tscn")
	var boss_scene: PackedScene = load("res://combat/boss.tscn")

	# Bosque: posiciones aleatorias pero fijas (misma semilla), separadas entre sí.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < 10 and tries < 500:
		tries += 1
		var p := Vector2(rng.randf_range(800.0, 1520.0), rng.randf_range(360.0, 1240.0))
		var ok := not _in_water(p)
		for q in placed:
			if q.distance_to(p) < 110.0:
				ok = false
		if ok:
			placed.append(p)
	for i in placed.size():
		_spawn(enemy_scene, "Bosque%d" % (i + 1), placed[i], FOREST_ENEMY)

	# Mazmorra: enemigos más fuertes antes de la cámara del jefe.
	var dungeon := [Vector2(1700, 420), Vector2(1880, 420), Vector2(1700, 1180),
		Vector2(1880, 1180), Vector2(1790, 620), Vector2(1790, 980)]
	for i in dungeon.size():
		# los espectros alternan: uno cuerpo a cuerpo, el siguiente lanzador de orbes
		var cfg: Dictionary = DUNGEON_ENEMY.duplicate()
		if i % 2 == 1:
			cfg["archetype"] = "ranged"
			cfg["windup"] = 0.7
			cfg["cooldown"] = 1.8
			cfg["hp"] = 10
		_spawn(enemy_scene, "Mazmorra%d" % (i + 1), dungeon[i], cfg)

	var boss = _spawn(boss_scene, "Boss", Vector2(2160, 800), BOSS)
	boss.defeated.connect(_on_boss_defeated)
	var bar := BossBar.new()
	bar.setup(boss, "Guardián de la Mazmorra", player)
	add_child(bar)

func _track_for(zone: String) -> String:
	if zone == "Cámara del Guardián" and victory_shown:
		return "dungeon"   # el jefe ya cayó: la música de combate se apaga
	return ZONE_MUSIC.get(zone, "village")

func _on_boss_defeated() -> void:
	victory_shown = true
	Sfx.play("victory", 0.0)
	music.play_track(_track_for(current_zone))
	banner.text = "¡Has derrotado al Guardián!\nFin de la demo"
	banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(banner, "modulate:a", 0.0, 1.5)

# ---------- decoración ----------

func _tree(pos: Vector2, variant: int) -> void:
	add_child(Prop25D.make("res://assets/props/tree_%d.png" % variant, pos, 9.0, 4.5, 84.0, 8.0))

func _build_trees() -> void:
	# Pueblo: árboles de flores colocados a mano, lejos del lago y de los caminos.
	for p in [Vector2(160, 345), Vector2(310, 335), Vector2(140, 650), Vector2(130, 1235),
			Vector2(420, 1262), Vector2(670, 1235), Vector2(660, 655), Vector2(125, 985), Vector2(690, 340)]:
		_tree(p, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var lane := Rect2(700, 730, 900, 140)   # camino libre hacia la mazmorra
	var area := Rect2(740, 340, 820, 920)
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 900:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var v := rng.randi_range(0, 1)
		if lane.has_point(p) or _in_water(p):
			continue
		var ok := true
		for e in enemy_positions:
			if e.distance_to(p) < 60.0:
				ok = false
		if p.distance_to(CAPITANA_POS) < 80.0:
			ok = false
		if ok:
			_tree(p, v)
			placed += 1

func _build_props() -> void:
	for b in LayoutData.BUSHES:
		add_child(Prop25D.make("res://assets/props/bush_%d.png" % int(b[2]), Vector2(b[0], b[1]), 0.0, 2.4, 0.0, 4.0))
	for r in LayoutData.ROCKS:
		var pos := Vector2(r[0], r[1])
		var clear := true
		for e in enemy_positions:
			if e.distance_to(pos) < 70.0:
				clear = false
		if clear:
			add_child(Prop25D.make("res://assets/props/rock_%d.png" % int(r[2]), pos, 11.0, 0.0, 0.0, 6.0))
	for t in LayoutData.TORCHES:
		add_child(Torch.make(Vector2(t[0], t[1])))

# ---------- cámara y avisos ----------

func _setup_camera() -> void:
	rig = CamRig.new()
	rig.target = player
	rig.bounds = Rect2(BOUNDS.position * W.S, BOUNDS.size * W.S)
	add_child(rig)
	rig.snap()

func _build_labels() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	zone_label = _make_label(layer, Control.PRESET_CENTER_TOP, 28)
	zone_label.offset_top = 36.0
	banner = _make_label(layer, Control.PRESET_CENTER, 36)

func _make_label(layer: CanvasLayer, preset: int, size: int) -> Label:
	var l := Label.new()
	l.set_anchors_preset(preset)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.modulate.a = 0.0
	layer.add_child(l)
	return l

func _zone_at(pos: Vector2) -> String:
	for z in ZONES:
		var r: Rect2 = z["rect"]
		if r.has_point(pos):
			return z["name"]
	return ""

func _update_zone() -> void:
	var zone := _zone_at(W.xz(player.global_position))
	if zone == "" or zone == current_zone:
		return
	current_zone = zone
	music.play_track(_track_for(zone))
	atmos.set_zone(ZONE_MUSIC.get(zone, "village"))
	zone_label.text = zone
	if zone_tween:
		zone_tween.kill()
	zone_label.modulate.a = 0.0
	zone_tween = create_tween()
	zone_tween.tween_property(zone_label, "modulate:a", 1.0, 0.3)
	zone_tween.tween_interval(1.8)
	zone_tween.tween_property(zone_label, "modulate:a", 0.0, 0.6)
