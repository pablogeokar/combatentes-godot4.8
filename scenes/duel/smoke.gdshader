shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age;
varying float life;
varying float seed;

void vertex() {
	seed = UV2.y * 6.283185;
	life = clamp((age - 0.29 - UV2.x * 0.46) / 0.66, 0.0, 1.0);
	float spin = seed + life * 1.8;
	float radius = 0.075 + 0.17 * life;
	vec3 offset = vec3(radius * cos(spin), 0.09 + 0.94 * UV2.x + 0.48 * life, radius * sin(spin));
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float size = 0.36 + 0.56 * life;
	POSITION = PROJECTION_MATRIX * vec4(center + mat3(VIEW_MATRIX) * offset + VERTEX * size, 1.0);
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 u = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1,0)), u.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), u.x), u.y);
}

void fragment() {
	vec2 p = UV - 0.5;
	float density = smoothstep(0.0, 0.24, life) * (1.0 - smoothstep(0.26, 1.0, life));
	if (density < 0.001 || dot(p,p) > 0.25) discard;
	vec2 q = p * 5.0 + vec2(seed * 3.0, -life * 1.6);
	float f = noise_at(q) * 0.57 + noise_at(q * 2.1 + life) * 0.29 + noise_at(q * 4.3) * 0.14;
	float cloud = smoothstep(0.18, 0.68, f - length(p) * 0.56);
	ALBEDO = mix(vec3(0.48, 0.89, 0.98), vec3(0.38, 0.42, 0.48), smoothstep(0.1, 0.77, life));
	ALPHA = density * cloud * (1.0 - smoothstep(0.2, 0.5, length(p))) * 0.52;
}
