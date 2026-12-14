shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

// Sprite 2D en el mundo 3D (árboles, arbustos, casas): billboard vertical + viento + translucidez.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.0;       // amplitud del viento en metros
uniform float speed = 1.4;
uniform float fade = 1.0;       // 1 = opaco
uniform float stretch = 1.3;    // compensa la inclinación de la cámara

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float w = sin(TIME * speed + origin.x * 1.44 + origin.z * 0.64)
		+ 0.5 * sin(TIME * speed * 2.3 + origin.x * 2.88);
	vec3 world = origin + right * (VERTEX.x * sx + w * sway * h * h) + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy * stretch;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a * fade;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize(vec3(0.0, 0.6, 0.8));
}
