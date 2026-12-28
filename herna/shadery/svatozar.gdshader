shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Zlatá záře za obřím brkem: střed a pomalu se otáčející paprsky.

uniform vec3 color : source_color = vec3(1.0, 0.72, 0.28);
uniform float power = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rays = 0.5 + 0.5 * sin(a * 14.0 + TIME * 0.35);
	rays = mix(rays, 0.5 + 0.5 * sin(a * 9.0 - TIME * 0.22 + 1.7), 0.45);
	float body = exp(-r * 4.2) * 0.85 + rays * rays * 0.4 * smoothstep(1.0, 0.15, r);
	ALBEDO = mix(color, vec3(1.0, 0.86, 0.5), exp(-r * 5.0));
	ALPHA = clamp(power * body * smoothstep(1.0, 0.72, r), 0.0, 1.0);
}
