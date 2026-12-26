shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Chama procedural da lamparina: gota que se estreita para cima e tremula com o tempo.
uniform float flicker = 1.0;
uniform float seed = 0.0;
void vertex() {
	// Billboard só no eixo vertical (como o BILLBOARD_FIXED_Y do Godot): a chama fica de pé.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
}
void fragment() {
	float t = TIME * 7.0 + seed;
	vec2 p = UV * 2.0 - 1.0; // x: -1..1, y: -1 (topo) .. 1 (base)
	float h = 1.0 - (p.y + 1.0) * 0.5; // 0 na base, 1 no topo
	float sway = 0.12 * sin(t + h * 4.0) * h + 0.05 * sin(t * 2.3 + 1.7) * h;
	float width = mix(0.62, 0.0, pow(h, 0.8)) * (0.9 + 0.1 * sin(t * 1.7));
	float body = 1.0 - smoothstep(width * 0.55, width, abs(p.x - sway));
	body *= smoothstep(0.0, 0.18, h) * (1.0 - smoothstep(0.72 + 0.08 * sin(t * 1.3), 1.0, h));
	vec3 hot = mix(vec3(1.0, 0.93, 0.7), vec3(1.0, 0.45, 0.08), smoothstep(0.1, 0.8, h));
	ALBEDO = hot * 1.6;
	ALPHA = clamp(body * flicker, 0.0, 1.0);
}
