shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float wear = 0.7;
uniform int substrate; // 0 limestone, 1 wood, 2 metal, 3 shore
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float noise_at(vec2 p) {
	return texture(grain, p).r;
}

void fragment() {
	vec2 p = local.xz + local.y * vec2(0.31, 1.0);
	if (substrate == 1) {
		if (abs(local.x) > abs(local.z)) {
			p = local.zx + local.y * vec2(0.31, 1.0);
		}
		p = vec2(p.x * 0.18, p.y * 3.8 + 0.24 * noise_at(p * 0.6));
	}
	float field = noise_at(p * 0.41);
	float grit = noise_at(p * 3.2);
	float relief = field * 0.75 + grit * 0.25;
	float shade = (relief - 0.5) * 0.59 + (grit - 0.5) * 0.23;
	float edge = min(UV.x, UV.y);
	ROUGHNESS = 0.84;
	if (substrate == 0) {
		shade *= 0.53;
		float seam = min(edge, 1.0 - max(UV.x, UV.y));
		float fault = abs(field + 0.08 * grit - 0.54);
		float crack = (1.0 - smoothstep(0.002, 0.022, fault))
			* (1.0 - smoothstep(0.0, 0.32, seam)) * smoothstep(0.27, 0.57, noise_at(p * 0.16));
		shade -= 0.23 * crack;
		float aa = max(fwidth(seam), 0.001);
		if (local.y > -0.001) {
			float groove = 1.0 - smoothstep(0.003, 0.005 + aa, abs(seam - 0.046));
			shade -= 0.21 * groove * (1.0 - smoothstep(0.012, 0.045, aa));
		}
		shade -= 0.24 * (1.0 - smoothstep(0.0, 0.07, seam));
	} else if (substrate == 1) {
		shade += 0.15 * sin(53.0 * p.y + field * 15.0);
		ROUGHNESS = 0.57;
	} else if (substrate == 2) {
		METALLIC = 0.59;
		ROUGHNESS = 0.36 + 0.24 * relief;
	}
	ALBEDO = COLOR.rgb * (1.0 + wear * shade);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = dFdx(relief) * a + dFdy(relief) * b;
	NORMAL = normalize(NORMAL - sign(det) * slope * wear * 0.005 / max(abs(det), 0.0000001));
}
