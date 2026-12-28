shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Světelný kužel pod lampou. UV.y roste od lampy k zemi.

uniform vec3 color : source_color = vec3(1.0, 0.72, 0.36);
uniform float power = 0.26;

void fragment() {
	float edge = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	// Plášť válce má v Godotu UV.y jen do poloviny.
	float fall = pow(clamp(1.0 - UV.y * 2.0, 0.0, 1.0), 1.3);
	ALBEDO = color;
	ALPHA = power * fall * smoothstep(0.0, 0.75, edge);
}
