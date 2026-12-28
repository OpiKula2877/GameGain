shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Závoj polární záře: svislé paprsky, dole ostrá hrana, nahoře se ztrácí. UV.y roste dolů.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 low : source_color = vec3(0.2, 1.0, 0.6);
uniform vec3 high : source_color = vec3(0.4, 0.3, 1.0);
uniform float shift = 0.0;
uniform float power = 0.7;

float wave(float x, float t) {
	return sin(x * 0.045 + t * 0.21 + shift) * 9.0 + sin(x * 0.11 - t * 0.33 + shift * 2.0) * 3.5;
}

void vertex() {
	VERTEX.z += wave(VERTEX.x, TIME);
	VERTEX.y += sin(VERTEX.x * 0.032 + TIME * 0.17 + shift) * 6.0;
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = UV.x * 5.0 + shift;
	float rays = texture(noise, vec2(x * 1.7 + TIME * 0.006, up * 0.05 + shift)).r;
	float fine = texture(noise, vec2(x * 5.3 - TIME * 0.011, up * 0.03 + 0.4)).r;
	float body = smoothstep(0.72, 0.98, rays * 0.65 + fine * 0.35);
	float patches = smoothstep(0.76, 0.93, texture(noise, vec2(x * 0.21 - TIME * 0.004, 0.3 + shift)).r);
	float fall = smoothstep(0.0, 0.10, up) * pow(1.0 - up, 1.7);
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	ALBEDO = mix(low, high, smoothstep(0.1, 0.8, up));
	ALPHA = clamp(power * fall * ends * (0.12 + 1.5 * body * body) * (0.15 + 1.1 * patches), 0.0, 1.0);
}
