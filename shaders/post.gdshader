shader_type canvas_item;

// Post-proceso 2.5D: desenfoque "tilt-shift" arriba y abajo (efecto maqueta/profundidad),
// resplandor (bloom) en las zonas muy claras, corrección de color y viñeta.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float vignette : hint_range(0.0, 1.0) = 0.38;
uniform float saturation = 1.14;
uniform float contrast = 1.06;
uniform float tilt = 1.0;
uniform float bloom = 0.35;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen_tex, uv).rgb;

	float d = abs(uv.y - 0.5) * 2.0;
	float blur = smoothstep(0.55, 1.0, d) * 2.4 * tilt;
	if (blur > 0.05) {
		vec3 acc = c;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			acc += texture(screen_tex, uv + vec2(cos(a), sin(a)) * px * blur).rgb;
		}
		c = acc / 9.0;
	}

	if (bloom > 0.0) {
		vec3 g = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec3 s = texture(screen_tex, uv + vec2(cos(a), sin(a)) * px * 8.0).rgb;
			g += max(s - vec3(0.86), vec3(0.0));
		}
		c += g / 8.0 * bloom * 2.2;
	}

	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;

	vec2 q = uv - 0.5;
	float v = smoothstep(0.32, 0.95, length(q * vec2(1.0, 1.15)));
	c *= 1.0 - v * vignette;
	COLOR = vec4(c, 1.0);
}
