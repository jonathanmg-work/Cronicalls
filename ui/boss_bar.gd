class_name BossBar
extends CanvasLayer

var boss: Node3D
var health: Health
var player: Node3D
var bar: ProgressBar
var box: VBoxContainer

func setup(boss_node: Node3D, title: String, player_node: Node3D) -> void:
	boss = boss_node
	health = boss_node.get_node("Health")
	player = player_node
	layer = 5
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 86.0
	box.visible = false
	add_child(box)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiTheme.title_font())
	label.add_theme_color_override("font_color", UiTheme.GOLD)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	box.add_child(label)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 18)
	bar.show_percentage = false
	bar.max_value = health.max_health
	bar.value = health.current
	var fill := UiTheme.flat(Color(0.85, 0.16, 0.22), Color(0, 0, 0, 0), 0, 4)
	var back := UiTheme.flat(Color(0.08, 0.03, 0.06, 0.92), Color(0, 0, 0, 0), 0, 4)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.tex_style("res://assets/ui/barframe.png", 12, Vector4(5, 5, 5, 5)))
	frame.add_child(bar)
	box.add_child(frame)
	health.changed.connect(func(cur: int, mx: int):
		bar.max_value = mx
		bar.value = cur)

func _process(_delta: float) -> void:
	var alive := is_instance_valid(boss) and not boss.is_queued_for_deletion() and health.current > 0
	box.visible = alive and is_instance_valid(player) and W.dist(boss.global_position, player.global_position) < 700.0
