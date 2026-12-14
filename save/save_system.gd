class_name SaveSystem

# Lectura y escritura del archivo de guardado (user://savegame.json).
const PATH := "user://savegame.json"

# Enemigos derrotados (por nombre de nodo). Es estático para sobrevivir a recargar la escena.
static var defeated: Array = []

static func has_save() -> bool:
	return FileAccess.file_exists(PATH)

static func delete() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

static func read() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

static func write(data: Dictionary) -> bool:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	return true

static func collect(player: Node) -> Dictionary:
	var stats := player.get_node("Stats") as CharacterStats
	var skills := player.get_node("Skills") as SkillTree
	var inv := player.get_node("Inventory") as Inventory
	var quests := player.get_node("Quests") as QuestLog
	var health := player.get_node("Health") as Health
	return {
		"level": stats.level, "xp": stats.xp, "skill_points": stats.skill_points,
		"attributes": stats.attributes,
		"ranks": skills.ranks,
		"items": inv.items, "equipped": inv.equipped, "gold": inv.gold,
		"quest_states": quests.states, "quest_progress": quests.progress,
		"hp": health.current,
		"pos": [W.xz(player.global_position).x, W.xz(player.global_position).y],   # en píxeles de diseño (compatible con partidas antiguas)
		"defeated": defeated,
	}

static func _ints(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			out[String(k)] = int(d[k])
	return out

static func apply(player: Node, data: Dictionary) -> void:
	var stats := player.get_node("Stats") as CharacterStats
	var skills := player.get_node("Skills") as SkillTree
	var inv := player.get_node("Inventory") as Inventory
	var quests := player.get_node("Quests") as QuestLog
	var health := player.get_node("Health") as Health

	stats.level = int(data.get("level", 1))
	stats.xp = int(data.get("xp", 0))
	stats.skill_points = int(data.get("skill_points", 0))
	var attrs := _ints(data.get("attributes", {}))
	if not attrs.is_empty():
		stats.attributes = attrs
	stats.xp_changed.emit(stats.xp, stats.xp_to_next())

	skills.ranks = _ints(data.get("ranks", {}))
	inv.items = _ints(data.get("items", {}))
	inv.gold = int(data.get("gold", 0))
	var eq := {}
	var saved_eq = data.get("equipped", {})
	if saved_eq is Dictionary:
		for k in saved_eq:
			eq[String(k)] = String(saved_eq[k])
	inv.equipped = eq
	quests.states = _ints(data.get("quest_states", {}))
	quests.progress = _ints(data.get("quest_progress", {}))

	defeated = []
	var saved_def = data.get("defeated", [])
	if saved_def is Array:
		for n in saved_def:
			defeated.append(String(n))
	if not (Net.active and not Net.is_host):   # un cliente recibe los caídos del anfitrión
		for e in player.get_tree().get_nodes_in_group("enemies"):
			if String(e.name) in defeated:
				e.queue_free()

	var pos = data.get("pos", null)
	if pos is Array and pos.size() == 2:
		player.global_position = W.to3(Vector2(float(pos[0]), float(pos[1])))

	# Avisar a la interfaz y recalcular la vida máxima, y después poner la vida guardada.
	skills.changed.emit()
	inv.changed.emit()
	quests.changed.emit()
	health.set_max(player._total_max_health(), false)
	health.current = clampi(int(data.get("hp", health.max_health)), 1, health.max_health)
	health.changed.emit(health.current, health.max_health)
