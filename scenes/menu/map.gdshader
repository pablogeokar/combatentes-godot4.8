shader_type canvas_item;
render_mode unshaded;

// Contour lines on a dark field map, scaled in viewport pixels.
float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x),
		mix(hash(i+vec2(0,1)), hash(i+vec2(1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) / SCREEN_PIXEL_SIZE * max(SCREEN_PIXEL_SIZE.x, SCREEN_PIXEL_SIZE.y);
	vec2 uv = p * 3.2 + vec2(18.7, 5.3);
	float terrain = noise(uv) + 0.32*noise(uv*2.4) + 0.13*noise(uv*5.1) + 0.035*noise(uv*13.);
	float band = terrain * 15.;
	float line = 1. - smoothstep(0., max(fwidth(band)*1.25, .02), abs(fract(band)-.5));
	vec2 cell = abs(fract(p * 10.) - .5);
	float grid = 1. - smoothstep(.0, .018, min(cell.x, cell.y));
	float crosshair = (1. - smoothstep(.045,.06,max(cell.x,cell.y))) * grid;
	vec3 base = mix(vec3(.055,.081,.073),vec3(.225,.246,.167),terrain*.75);
	base += vec3(.62,.58,.34) * (line*.105 + grid*.11 + crosshair*.32);
	base *= 1. - .68*smoothstep(.23,.78,length(UV-.5));
	base += (hash(floor(FRAGCOORD.xy))-.5)*.029;
	COLOR = vec4(base,1.);
}
