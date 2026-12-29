shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Věc viděná rentgenem: obrysy svítí, plochy skoro nejsou vidět.

uniform vec3 tint : source_color = vec3(0.3, 1.0, 0.95);
uniform float fill = 0.10;
uniform float edge = 0.7;

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
	ALBEDO = tint * (fill + rim * edge);
}
