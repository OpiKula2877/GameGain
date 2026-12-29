shader_type spatial;
render_mode cull_back;
// Voda, která přetéká na podlahu: průhledná, s pěnou a odlesky.

uniform sampler2D waves : hint_normal, filter_linear_mipmap, repeat_enable;
/// Kolik podlahy je pod vodou, 0 až 1. Ze začátku jen louže.
uniform float amount = 0.0;

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 slow = texture(waves, pos.xz * 0.045).xy - 0.5;
	vec2 ripple = texture(waves, pos.xz * 0.16 + TIME * 0.02).xy + texture(waves, pos.zx * 0.23 - TIME * 0.026).xy - 1.0;
	// Louže rostou od van a slévají se.
	float home = length((vec2(abs(pos.x) - 3.35, pos.z - 0.6)) * vec2(0.55, 0.8));
	float reach = amount * 9.0 - home + (slow.x + slow.y) * 3.2;
	float wet = smoothstep(0.0, 0.12, reach);
	float rim = wet * (1.0 - smoothstep(0.1, 0.4, reach));
	float foam = max(rim * 0.7, smoothstep(0.5, 0.75, ripple.x + ripple.y * 0.6));
	ALBEDO = mix(vec3(0.10, 0.60, 0.70), vec3(0.95, 1.0, 1.0), foam);
	ALPHA = wet * mix(0.45 + 0.25 * amount, 0.85, foam);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
	NORMAL_MAP = texture(waves, pos.xz * 0.28 + TIME * 0.03).xyz;
	NORMAL_MAP_DEPTH = 0.35;
}
