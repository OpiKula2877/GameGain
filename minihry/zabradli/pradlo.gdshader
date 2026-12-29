shader_type spatial;
render_mode cull_disabled;
// Prádlo na šňůře. Nahoře drží kolíčky, dole vlaje podle větru.

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 stripe : source_color = vec4(1.0);
uniform float stripes = 0.0;
uniform float wind = 0.0;
uniform float phase = 0.0;
/// Čas násobený silou větru. Počítá ho scéna, aby se vlnění při poryvu nepřeskočilo.
uniform float flow = 0.0;
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	float free = UV.y * UV.y;
	float strong = abs(wind);
	VERTEX.x += wind * free * 0.55;
	VERTEX.y += strong * free * 0.22;
	float wave = sin(UV.x * 5.0 + UV.y * 3.0 - flow * 2.0 + phase) + 0.5 * sin(UV.x * 11.0 - flow * 3.1 + phase * 2.0);
	VERTEX.z += wave * free * (0.05 + 0.17 * strong) + strong * free * 0.2;
}

void fragment() {
	float band = step(0.5, fract(UV.x * stripes));
	ALBEDO = mix(tint.rgb, stripe.rgb, stripes > 0.0 ? band : 0.0);
	NORMAL_MAP = texture(weave, UV * 3.0).rgb;
	NORMAL_MAP_DEPTH = 0.5;
	ROUGHNESS = 0.95;
	BACKLIGHT = ALBEDO * 0.35;
}
