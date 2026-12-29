shader_type spatial;
render_mode specular_disabled;
// Zem pod trávou: posekané plochy mají barvu hráče a pruhy jako trávník na stadionu.

uniform sampler2D lawn : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D grass : source_color, repeat_enable;
uniform vec2 size = vec2(13.0, 7.5);
uniform vec3 mine : source_color = vec3(1.0, 0.54, 0.24);
uniform vec3 yours : source_color = vec3(0.31, 0.76, 0.85);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 who = texture(lawn, at / size + 0.5).rg;
	float most = max(who.r, who.g);
	float cut = smoothstep(0.38, 0.55, most);
	vec3 blade = texture(grass, at * 0.55).rgb;
	float light = dot(blade, vec3(0.34, 0.5, 0.16));
	vec3 owner = who.r > who.g ? mine : yours;
	float stripe = 0.92 + 0.08 * sign(sin((at.x + at.y) * 5.0));
	float rim = smoothstep(0.38, 0.5, most) * (1.0 - smoothstep(0.5, 0.75, most));
	vec3 mown = owner * (0.5 + 2.0 * light) * stripe * (1.0 - 0.35 * rim);
	ALBEDO = mix(blade * vec3(0.5, 0.62, 0.36), mown, cut);
	ROUGHNESS = 0.95;
}
