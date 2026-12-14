class_name CharacterStats
extends Node

signal leveled_up(new_level: int)
signal xp_changed(xp: int, to_next: int)

const MAX_LEVEL := 10

@export_enum("guerrero", "mago", "picaro") var character_class: String = "guerrero"

var level: int = 1
var xp: int = 0
var skill_points: int = 0
var attributes: Dictionary = {}

func _ready() -> void:
	attributes = ClassData.CLASSES[character_class]["attrs"].duplicate()

func modifier(attr: String) -> int:
	return floori((attributes[attr] - 10) / 2.0)

func max_health() -> int:
	var die: int = ClassData.CLASSES[character_class]["hit_die"]
	var con := modifier("con")
	var first := maxi(die + con, 1)
	var per_level := maxi(die / 2 + 1 + con, 1)
	return first + (level - 1) * per_level

func roll_damage() -> int:
	var attr: String = ClassData.CLASSES[character_class]["attack_attr"]
	return maxi(randi_range(1, 4) + modifier(attr), 1)

func xp_to_next() -> int:
	return 40 * level

func add_xp(amount: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= xp_to_next():
		xp -= xp_to_next()
		_level_up()
	xp_changed.emit(xp, xp_to_next())

func _level_up() -> void:
	level += 1
	skill_points += 2
	if level % 2 == 0:
		for a in ClassData.CLASSES[character_class]["growth"]:
			attributes[a] += 1
	Sfx.play("levelup")
	leveled_up.emit(level)
