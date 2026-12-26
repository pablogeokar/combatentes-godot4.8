shader_type spatial;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D oak : source_color, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	// The charts share the wall map. Other surfaces have U = 0.
	vec2 p = pos.xy + pos.z * vec2(0.35, 1.0);
	vec2 grain = 0.5 + 0.27 * (abs(fract(p * vec2(0.13, 0.33)) * 2.0 - 1.0) - 0.5);
	float tone = texture(oak, grain).r;
	ALBEDO = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))), 0.16) * (0.62 + tone * 1.4);
	ALBEDO *= mix(0.64, 0.94, smoothstep(-2.5, 0.0, pos.z));
	ROUGHNESS = 0.74;
	if (UV.x > 0.1) {
		ALBEDO = texture(atlas, UV).rgb * 0.83;
	} else if (COLOR.r > 0.54 && COLOR.b < 0.2) {
		METALLIC = 0.36;
		ROUGHNESS = 0.38;
	}
}
