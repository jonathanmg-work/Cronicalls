class_name SkillTree
extends Node

signal changed

var ranks: Dictionary = {}   # id -> rango

func _stats() -> CharacterStats:
	return get_parent().get_node("Stats")

func rank(id: String) -> int:
	return ranks.get(id, 0)

# Devuelve "" si se puede subir, o el motivo por el que no.
func block_reason(id: String) -> String:
	var d: Dictionary = SkillData.SKILLS[id]
	if rank(id) >= d["max"]:
		return "Rango máximo"
	var stats := _stats()
	if d.has("req_level") and stats.level < d["req_level"]:
		return "Requiere nivel %d" % d["req_level"]
	if d.has("requires") and rank(d["requires"]) == 0:
		return "Requiere: " + SkillData.SKILLS[d["requires"]]["nombre"]
	if stats.skill_points <= 0:
		return "Sin puntos de habilidad"
	return ""

func learn(id: String) -> void:
	if block_reason(id) != "":
		return
	_stats().skill_points -= 1
	ranks[id] = rank(id) + 1
	Sfx.play("levelup", -8.0, 1.3)
	changed.emit()

func damage_bonus() -> int:
	return rank("fuerza")

func health_bonus() -> int:
	return rank("vitalidad") * 3

func speed_multiplier() -> float:
	return 1.0 + 0.1 * rank("celeridad")
