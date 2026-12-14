class_name Health
extends Node

signal changed(current: int, maximum: int)
signal died
signal damaged(amount: int)

@export var max_health: int = 3
var current: int

func _ready() -> void:
	current = max_health

func take_damage(amount: int) -> void:
	if current <= 0:
		return
	var applied := mini(amount, current)
	current = maxi(current - amount, 0)
	damaged.emit(applied)
	changed.emit(current, max_health)
	if current == 0:
		died.emit()

func set_max(new_max: int, heal_full: bool = true) -> void:
	max_health = new_max
	if heal_full:
		current = max_health
	current = mini(current, max_health)
	changed.emit(current, max_health)

func heal(amount: int) -> void:
	if current <= 0:
		return
	current = mini(current + amount, max_health)
	changed.emit(current, max_health)
