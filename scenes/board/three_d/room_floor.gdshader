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
	// Mirror the clear stone in the center beneath the freestanding furniture.
	ALBEDO = texture(room, stone).rgb * mix(0.58, 0.25, smoothstep(9.4, 11.2, edge));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
