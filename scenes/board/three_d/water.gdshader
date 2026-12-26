shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float speed = 1.0;

void fragment() {
	float t = TIME * speed;
	vec2 p = UV * vec2(0.85, 1.8);
	float wave = texture(grain, p + vec2(0.017, 0.033) * t).r;
	float drift = texture(grain, p * 1.6 - vec2(0.021, 0.025) * t).r;
	float shore = pow(length(pow(abs(2.0 * UV - 1.0), vec2(4.0))), 0.25);
	float depth = shore + 0.13 * (wave - 0.5);
	float glint = smoothstep(1.36, 1.65, wave + drift);
	vec3 pool = mix(vec3(0.09, 0.24, 0.29), vec3(0.21, 0.46, 0.45), smoothstep(0.25, 0.94, depth));
	ALBEDO = pool * (0.8 + 0.44 * wave) + glint * 0.33 + 0.11 * smoothstep(0.967, 1.0, sin(depth * 65.0 + t)) * smoothstep(0.66, 0.94, shore);
	NORMAL = normalize(NORMAL + vec3(wave - 0.5, drift - 0.5, 0.0) * 0.42);
	ROUGHNESS = 0.24;
}
