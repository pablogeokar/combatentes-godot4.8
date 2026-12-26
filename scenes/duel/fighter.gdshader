shader_type spatial;

uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform mat4 left_arm;
uniform mat4 right_arm;
uniform mat4 torso;
uniform mat4 optics;
uniform bool enemy;
uniform float hit;
uniform float dissolve;
varying vec3 local;

void vertex() {
	local = VERTEX;
	if (enemy && VERTEX.y >= 0.0405 && VERTEX.y <= 0.0645 && COLOR.b > COLOR.r) {
		COLOR.rgb = vec3(0.52, 0.032, 0.016);
	}
	// The model stores rigid accessory and arm groups in the second UV channel.
	if (UV2.x > 0.1) {
		mat4 joint = UV2.x < 0.5 ? left_arm : right_arm;
		if (abs(UV2.x - 0.5) < 0.05) joint = optics;
		VERTEX = (joint * vec4(VERTEX, 1.0)).xyz;
		NORMAL = mat3(joint) * NORMAL;
	}
	float weight = smoothstep(0.28, 0.56, local.y);
	VERTEX = mix(VERTEX, (torso * vec4(VERTEX, 1.0)).xyz, weight);
	NORMAL = normalize(mix(NORMAL, mat3(torso) * NORMAL, weight));
}

void fragment() {
	vec3 surface = texture(grain, UV).rgb;
	float edge = local.y + 0.23 * surface.r - dissolve * 1.65;
	if (edge < 0.0) discard;
	ALBEDO = COLOR.rgb * surface;
	METALLIC = 0.12;
	ROUGHNESS = 0.78;
	EMISSION = vec3(1.0, 0.46, 0.10) * (hit + (dissolve > 0.0 ? 1.0 - smoothstep(0.0, 0.065, edge) : 0.0));
}
