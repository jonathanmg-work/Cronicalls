shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Brillos y ondas animadas sobre el agua (el color base ya está pintado en el terreno).
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 32.0;   // a píxeles de diseño
}

float wave(vec2 p) {
	return sin(p.x * 0.11 + TIME * 0.9) + sin(p.y * 0.17 - TIME * 0.7) + sin((p.x + p.y) * 0.07 + TIME * 0.5)
		+ 0.6 * sin((p.x - p.y * 1.3) * 0.21 - TIME * 1.3);
}

void fragment() {
	float w = wave(wpos);
	float glint = smoothstep(2.3, 3.1, w);
	float shade = smoothstep(-2.8, -1.2, w);
	ALBEDO = mix(vec3(0.05, 0.25, 0.45), vec3(1.0), glint);
	ALPHA = glint * 0.55 + (1.0 - shade) * 0.12;
}
