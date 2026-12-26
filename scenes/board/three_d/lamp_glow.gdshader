shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Halo de luz sempre voltado para a câmera. "core" controla a mistura entre o núcleo
// quente (pequeno e intenso) e o halo amplo; "flicker" acompanha a oscilação da chama.
uniform vec3 tint : source_color = vec3(1.0, 0.51, 0.13);
uniform float strength = 0.52;
uniform float falloff = 3.0;
uniform float flicker = 1.0;
void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.),
		vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = tint;
	ALPHA = strength * flicker * pow(max(0.0, 1.0 - d), falloff);
}
