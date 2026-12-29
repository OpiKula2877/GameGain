shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Vodorovný koberec mlhy. Pomalu teče a u věcí, které z něj trčí, se ztrácí.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth : hint_depth_texture, filter_linear;
uniform vec3 color : source_color = vec3(0.36, 0.58, 0.70);
uniform float thick = 0.6;

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, pos.xz * 0.021 + vec2(TIME * 0.0035, TIME * 0.001)).r;
	float b = texture(noise, pos.xz * 0.055 - vec2(TIME * 0.005, -TIME * 0.002)).r;
	float shape = smoothstep(0.74, 0.95, a * 0.6 + b * 0.4);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	vec2 away = abs(UV - 0.5) * 2.0;
	float rim = smoothstep(1.0, 0.6, max(away.x, away.y));
	ALBEDO = color * mix(0.55, 1.0, shape);
	ALPHA = thick * (0.25 + 0.75 * shape) * smoothstep(0.0, 1.6, gap) * rim * smoothstep(3.0, 9.0, -VERTEX.z);
}
