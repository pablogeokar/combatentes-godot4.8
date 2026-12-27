uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform mat4 left_arm;
uniform mat4 right_arm;
uniform mat4 torso;
uniform mat4 optics;
uniform mat4 grip;
uniform mat4 head;
uniform bool enemy;
uniform float hit;
uniform float age;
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
		if (abs(UV2.x - 0.625) < 0.05) joint = head;
		if (UV2.x > 0.9) joint = grip;
		VERTEX = mix(VERTEX, (joint * vec4(VERTEX, 1.0)).xyz, UV2.y);
		NORMAL = normalize(mix(NORMAL, mat3(joint) * NORMAL, UV2.y));
	}
	float weight = UV2.x > 0.1 ? 1.0 : smoothstep(0.28, 0.56, local.y);
	VERTEX = mix(VERTEX, (torso * vec4(VERTEX, 1.0)).xyz, weight);
	NORMAL = normalize(mix(NORMAL, mat3(torso) * NORMAL, weight));
}
