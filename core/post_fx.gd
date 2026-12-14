class_name PostFx
extends CanvasLayer

# Post-proceso de pantalla completa (tilt-shift, bloom, color, viñeta). Ver shaders/post.gdshader.

var rect: ColorRect
var mat: ShaderMaterial

func _ready() -> void:
	layer = 1
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/post.gdshader")
	if Controls.is_mobile():   # en celular se aligera: solo color y viñeta
		mat.set_shader_parameter("tilt", 0.0)
		mat.set_shader_parameter("bloom", 0.0)
	rect.material = mat
	add_child(rect)

func _process(_delta: float) -> void:
	rect.visible = GameSettings.effects
