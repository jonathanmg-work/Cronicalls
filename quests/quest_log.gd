class_name QuestLog
extends Node

signal changed

enum State { NONE, ACTIVE, READY, DONE }

var states: Dictionary = {}
var progress: Dictionary = {}
var tracker: Label

func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	tracker = Label.new()
	tracker.position = Vector2(14, 150)
	layer.add_child(tracker)
	changed.connect(_refresh_tracker)
	_refresh_tracker()

func state(id: String) -> int:
	return states.get(id, State.NONE)

func get_progress(id: String) -> int:
	return progress.get(id, 0)

func start(id: String) -> void:
	if state(id) != State.NONE:
		return
	states[id] = State.ACTIVE
	progress[id] = 0
	Sfx.play("quest")
	changed.emit()

# kind = tipo concreto de enemigo ("goblin", "wraith", "guardian"); también cuenta como "enemy".
func report_kill(kind: String) -> void:
	for id in states:
		if states[id] != State.ACTIVE:
			continue
		var q: Dictionary = QuestData.QUESTS[id]
		if q["target"] == kind or q["target"] == "enemy":
			progress[id] = mini(get_progress(id) + 1, q["count"])
			if progress[id] >= q["count"]:
				states[id] = State.READY
	changed.emit()

func turn_in(id: String, stats: CharacterStats, inventory: Inventory = null) -> void:
	if state(id) != State.READY:
		return
	var q: Dictionary = QuestData.QUESTS[id]
	states[id] = State.DONE
	Sfx.play("quest")
	stats.skill_points += q["reward_points"]
	if inventory != null:
		inventory.add_gold(int(q.get("reward_gold", 0)))
	if inventory != null:
		var rewards: Dictionary = q.get("reward_items", {})
		for item_id in rewards:
			inventory.add_item(item_id, rewards[item_id])
	stats.add_xp(q["reward_xp"])
	changed.emit()

func _refresh_tracker() -> void:
	var lines := PackedStringArray()
	for id in states:
		var q: Dictionary = QuestData.QUESTS[id]
		match states[id]:
			State.ACTIVE:
				lines.append("Misión: %s (%d/%d)" % [q["nombre"], get_progress(id), q["count"]])
			State.READY:
				lines.append("Misión: %s - ¡vuelve con %s!" % [q["nombre"], q["giver"]])
	tracker.text = "\n".join(lines)
