shader_type spatial;
// Bazén: dlaždice na dně, síť světla, která po nich běhá, a odlesk oblohy na hladině.

uniform sampler2D waves : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.20, 0.78, 0.86);
uniform vec3 deep : source_color = vec3(0.04, 0.42, 0.66);

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 spot(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Vzdálenost k hraně buňky, z ní je síť světla.
float net(vec2 p) {
	vec2 cell = floor(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(c + 0.5 + 0.42 * sin(TIME * 0.9 + 6.28 * spot(c)) - p);
			second = d < first ? first : min(second, d);
			first = min(first, d);
		}
	}
	return second - first;
}

void fragment() {
	vec2 ripple = (texture(waves, pos.xz * 0.11 + TIME * 0.012).xy + texture(waves, pos.zx * 0.17 - TIME * 0.017).xy - 1.0);
	vec2 p = pos.xz + ripple * 0.5;
	vec2 tile = abs(fract(p * 1.6) - 0.5);
	float gap = smoothstep(0.455, 0.49, max(tile.x, tile.y));
	vec3 color = mix(shallow, deep, smoothstep(0.0, -6.5, pos.z));
	color = mix(color, color * 0.72, gap);
	float light = 1.0 - smoothstep(0.0, 0.16, net(p * 0.85));
	ALBEDO = color + vec3(0.55, 0.62, 0.55) * light * 0.5;
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
	NORMAL_MAP = texture(waves, pos.xz * 0.2 + TIME * 0.02).xyz;
	NORMAL_MAP_DEPTH = 0.35;
}
