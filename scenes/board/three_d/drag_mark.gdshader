shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
// Marca de arrasto no tampo das casas: riscos paralelos sobre uma faixa de poeira.
// UV.x atravessa a faixa; UV.y corre ao longo dela, medida em "trail_length" unidades.
uniform vec3 tint : source_color = vec3(0.36, 0.27, 0.18);
uniform float opacity = 0.0;
uniform float trail_length = 1.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	float x = UV.x;
	float y = UV.y * trail_length;
	float scratches = 0.0;
	for (int i = 0; i < 6; i++) {
		float k = seed + float(i) * 7.13;
		float center = 0.18 + 0.64 * hash(k);
		float width = 0.012 + 0.03 * hash(k + 3.3);
		float wobble = 0.01 * sin(y * (5.0 + 4.0 * hash(k + 1.1)) + k);
		float line = 1.0 - smoothstep(width * 0.35, width, abs(x - center - wobble));
		scratches = max(scratches, line * (0.45 + 0.55 * hash(k + 1.9)));
	}
	float haze = 0.32 * (1.0 - smoothstep(0.12, 0.5, abs(x - 0.5)));
	float grain = 0.55 + 0.45 * hash(floor(y * 36.0) * 17.0 + floor(x * 28.0) + seed);
	float ends = smoothstep(0.0, 0.3, y) * smoothstep(0.0, 0.2, trail_length - y);
	ALBEDO = tint;
	ROUGHNESS = 1.0;
	ALPHA = clamp(opacity * ends * grain * max(scratches, haze), 0.0, 1.0);
}
