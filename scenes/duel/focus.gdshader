shader_type canvas_item;

uniform float focus;
uniform bool show_result;
uniform float caption_y;
uniform float caption_height;

void fragment() {
	float vignette = smoothstep(0.24, 0.74, length(UV - 0.5));
	float band = abs(UV.y - caption_y) / caption_height;
	float plate = (1.0 - smoothstep(0.5, 0.53, band)) * (1.0 - smoothstep(0.21, 0.55, abs(UV.x - 0.5)));
	if (!show_result) plate = 0.0;
	vec3 ink = mix(vec3(0.018, 0.033, 0.036), vec3(0.86, 0.65, 0.32), step(0.48, band) * plate);
	COLOR = vec4(ink, max(0.89 * plate, 0.56 * vignette * focus));
}
