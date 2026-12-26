shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.),
		vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0, 0.51, 0.13);
	ALPHA = 0.52 * pow(max(0.0, 1.0 - d), 3.0);
}
