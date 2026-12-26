shader_type spatial;
#include "res://scenes/duel/pose.gdshaderinc"

void fragment() {
	float spirit = smoothstep(0.06, 0.24, age);
	ALBEDO = COLOR.rgb * texture(grain, UV).rgb * (1.0 - spirit);
	METALLIC = 0.12;
	ROUGHNESS = 0.78;
	EMISSION = vec3(1.0, 0.46, 0.10) * hit + vec3(0.19, 0.66, 0.86) * spirit;
}
