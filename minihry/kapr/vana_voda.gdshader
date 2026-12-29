shader_type spatial;
render_mode cull_disabled;
// Hladina ve vaně: vlny od kapra, pěna u okrajů a oblý tvar vany.

uniform sampler2D waves : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 half_size = vec2(1.9, 0.8);
uniform float corner = 0.7;
/// Kde se kapr vzteká, v souřadnicích hladiny, a jak moc (0 až 1).
uniform vec2 fish = vec2(0.0);
uniform float power = 0.0;
uniform vec3 shallow : source_color = vec3(0.32, 0.84, 0.86);
uniform vec3 deep : source_color = vec3(0.05, 0.50, 0.62);

varying vec2 at;
varying float high;

float wave(vec2 p) {
	float far = length(p - fish);
	float ring = sin(far * 9.0 - TIME * 11.0) * exp(-far * 0.9) * (0.025 + 0.11 * power);
	return ring + 0.02 * sin(p.x * 3.0 + TIME * 2.1) + 0.015 * sin(p.y * 6.0 - TIME * 2.7 + p.x);
}

void vertex() {
	at = VERTEX.xz;
	high = wave(at);
	VERTEX.y += high;
	float e = 0.03;
	NORMAL = normalize(vec3(high - wave(at + vec2(e, 0.0)), e, high - wave(at + vec2(0.0, e))));
}

void fragment() {
	vec2 q = abs(at) - half_size + corner;
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	if (edge > 0.0) {
		discard;
	}
	vec2 ripple = texture(waves, at * 0.45 + TIME * 0.03).xy + texture(waves, at.yx * 0.7 - TIME * 0.04).xy - 1.0;
	vec3 color = mix(deep, shallow, clamp(0.45 + high * 5.0 + ripple.x * 0.8, 0.0, 1.0));
	float near = 1.0 - smoothstep(0.35, 1.25, length((at - fish) * vec2(0.75, 1.0)));
	float foam = smoothstep(-0.16, -0.02, edge + ripple.y * 0.16);
	foam = max(foam, smoothstep(0.32, 0.62, near * (0.45 + 0.7 * power) + ripple.x * 0.55 + ripple.y * 0.3));
	ALBEDO = mix(color, vec3(0.97, 1.0, 1.0), foam);
	ROUGHNESS = mix(0.08, 0.6, foam);
	NORMAL_MAP = texture(waves, at * 0.6 + TIME * 0.05).xyz;
	NORMAL_MAP_DEPTH = 0.4;
}
