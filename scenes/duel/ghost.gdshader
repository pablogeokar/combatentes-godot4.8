shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
#include "res://scenes/duel/pose.gdshaderinc"

void fragment() {
	float spirit = smoothstep(0.24, 0.44, age);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float luminosity = dot(COLOR.rgb, vec3(0.3, 0.6, 0.1));
	vec3 ice = mix(vec3(0.035, 0.31, 0.51), vec3(0.74, 1.0, 1.0), rim + luminosity * 0.56);
	float wave = sin(19.0 * local.x + age * 7.0) * cos(15.0 * local.z - age * 5.0);
	float edge = local.y + wave * 0.078 + 0.16 * texture(grain, UV * 1.8).r
		- 1.85 * smoothstep(0.43, 1.08, age);
	float veil = smoothstep(-0.18, 0.17, edge);
	ALBEDO = mix(vec3(0.19, 0.66, 0.86), ice, spirit) + vec3(0.26, 0.5, 0.5) * (1.0 - veil);
	ALPHA = mix(1.0, 0.29 + rim * 0.5, spirit) * veil * (1.0 - smoothstep(0.58, 1.04, age));
}
