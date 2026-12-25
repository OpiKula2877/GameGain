shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Trsy trávy ohýbané větrem. UV.y = 0 u kořene, 1 na špičce.

uniform vec3 root : source_color = vec3(0.07, 0.17, 0.05);
uniform vec3 tip : source_color = vec3(0.48, 0.58, 0.22);
varying vec3 tint;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.6 + world.x * 0.55 + world.z * 0.35) + 0.5 * sin(TIME * 3.7 + world.x * 1.9);
	float bend = UV.y * UV.y * 0.055 * wind;
	VERTEX.xz += (inverse(MODEL_MATRIX) * vec4(bend, 0.0, bend * 0.6, 0.0)).xz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	ALBEDO = mix(root, tip, UV.y) * tint;
	ROUGHNESS = 0.85;
	BACKLIGHT = tip * tint * 0.35 * UV.y;
	AO = mix(0.45, 1.0, UV.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
