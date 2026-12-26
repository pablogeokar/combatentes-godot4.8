shader_type spatial;
uniform sampler2D room : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 floor_pos;

void vertex() {
	floor_pos = VERTEX.xz;
}

void fragment() {
	// Continue the stone floor into shadow outside the open camera-facing walls.
	vec2 p = abs(floor_pos);
	float edge = max(p.x, p.y);
	vec2 uv = floor_pos / 22.0 + 0.5;
	vec2 stone = 0.5 + 0.18 * (abs(mod(uv * 5.0, 2.0) - 1.0) - 0.5);
	vec3 base = texture(room, uv).rgb;
	vec3 extra = texture(room, stone).rgb;
	ALBEDO = mix(base * 0.57, extra * 0.27, smoothstep(10.75, 11.2, edge));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
