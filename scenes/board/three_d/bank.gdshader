shader_type spatial;
// Margem dos lagos: areia molhada junto da água e grama no alto do barranco.
// Texturas CC0: assets/textures/terrain/CREDITS.md

uniform sampler2D sand_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float sand_scale = 1.3; // repetições por casa do tabuleiro
uniform float grass_scale = 2.2;
uniform float water_edge = 0.68; // meia largura da água, em unidades do lago (0..1)
uniform float grass_start = 0.91;
varying vec3 board_pos;

void vertex() {
	board_pos = VERTEX;
}

void fragment() {
	vec2 p = board_pos.xz;
	// UV guarda a posição relativa ao centro do lago: 0 no centro, 1 na borda.
	float d = max(abs(UV.x), abs(UV.y));
	float n = texture(grain, p * 0.31).r;
	float grass = smoothstep(grass_start - 0.03, grass_start + 0.03, d + (n - 0.5) * 0.24);
	float wet = 1.0 - smoothstep(water_edge, water_edge + 0.075, d);
	vec3 sand = texture(sand_color, p * sand_scale).rgb * mix(1.0, 0.52, wet);
	vec3 lawn = texture(grass_color, p * grass_scale).rgb * (0.82 + 0.34 * n);
	ALBEDO = mix(sand, lawn, grass);
	NORMAL_MAP = mix(texture(sand_normal, p * sand_scale).rgb, texture(grass_normal, p * grass_scale).rgb, grass);
	NORMAL_MAP_DEPTH = 0.85;
	ROUGHNESS = mix(mix(0.92, 0.38, wet), 0.85, grass);
	SPECULAR = 0.32;
}
