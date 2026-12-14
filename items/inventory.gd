class_name Inventory
extends Node

signal changed

var items: Dictionary = {}     # id -> cantidad
var equipped: Dictionary = {}  # slot -> id
var health: Health
var gold := 0

func _ready() -> void:
	InputSetup.ensure_action("use_potion", KEY_R, JOY_BUTTON_X)
	health = get_parent().get_node("Health")
	# Objetos iniciales para poder probar el equipo desde el principio.
	items = {"pocion_vida": 2, "espada_oxidada": 1}

func add_gold(n: int) -> void:
	gold += n
	changed.emit()

func spend_gold(n: int) -> bool:
	if gold < n:
		return false
	gold -= n
	changed.emit()
	return true

func count(id: String) -> int:
	return items.get(id, 0)

func add_item(id: String, amount: int = 1) -> void:
	items[id] = count(id) + amount
	changed.emit()

func remove_item(id: String, amount: int = 1) -> bool:
	if count(id) < amount:
		return false
	items[id] = count(id) - amount
	if items[id] <= 0:
		items.erase(id)
	changed.emit()
	return true

func equip(id: String) -> void:
	var data: Dictionary = ItemData.ITEMS[id]
	if not data.has("slot") or count(id) <= 0:
		return
	var slot: String = data["slot"]
	items[id] = count(id) - 1
	if items[id] <= 0:
		items.erase(id)
	if equipped.has(slot):
		var old: String = equipped[slot]
		items[old] = count(old) + 1
	equipped[slot] = id
	changed.emit()

func unequip(slot: String) -> void:
	if not equipped.has(slot):
		return
	var id: String = equipped[slot]
	equipped.erase(slot)
	items[id] = count(id) + 1
	changed.emit()

func use(id: String) -> bool:
	var data: Dictionary = ItemData.ITEMS[id]
	if not data.has("heal") or count(id) <= 0:
		return false
	if health.current >= health.max_health:
		return false
	remove_item(id)
	health.heal(data["heal"])
	Sfx.play("potion")
	return true

func _sum(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		total += ItemData.ITEMS[equipped[slot]].get(key, 0)
	return total

func damage_bonus() -> int:
	return int(_sum("damage"))

func health_bonus() -> int:
	return int(_sum("health"))

func speed_bonus() -> float:
	return _sum("speed")
