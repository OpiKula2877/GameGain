shader_type spatial;
// Tráva na rovině, skála ve svahu a hliněná cesta s kamínky.
// COLOR.r = vzdálenost od středu cesty (0 až 2 m), COLOR.g = výška kopce (0 až 1).

uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D large : filter_linear_mipmap, repeat_enable;

varying vec3 pos;
varying vec3 nor;

void vertex() {
	pos = VERTEX;
	nor = NORMAL;
}

vec3 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

// Normála ze tří průmětů rovnou v souřadnicích modelu.
vec3 tri_normal(sampler2D t, vec3 p, vec3 w, vec3 n, float power) {
	vec2 a = (texture(t, p.zy).xy * 2.0 - 1.0) * power;
	vec2 b = (texture(t, p.xz).xy * 2.0 - 1.0) * power;
	vec2 c = (texture(t, p.xy).xy * 2.0 - 1.0) * power;
	return normalize(vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z + n);
}

void fragment() {
	vec3 n = normalize(nor);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	float big = texture(large, pos.xz * 0.045).r;
	float mid = texture(large, pos.xz * 0.21).r;

	vec3 gp = pos * 0.42;
	vec3 rp = pos * 0.30;
	vec3 pp = pos * 0.50;
	vec3 g = mix(tri(grass, gp, w), tri(grass, gp * 0.31, w), 0.35);
	g *= mix(vec3(0.95, 0.95, 0.80), vec3(1.55, 1.28, 0.90), smoothstep(0.72, 1.0, big));
	g = mix(g, g * vec3(1.15, 1.0, 0.9), COLOR.g * 0.6);
	vec3 r = tri(rock, rp, w) * mix(vec3(1.55, 1.32, 0.88), vec3(1.50, 1.24, 0.95), COLOR.g);
	vec3 d = tri(path, pp, w) * mix(vec3(1.05), vec3(1.05, 0.97, 0.95), COLOR.g);
	vec3 go = tri(grass_o, gp, w);
	vec3 ro = tri(rock_o, rp, w);
	vec3 po = tri(path_o, pp, w);

	float steep = smoothstep(0.90, 0.72, n.y + (mid - 0.86) * 0.9 + (ro.r - 0.8) * 0.12);
	float road = smoothstep(0.80, 0.62, COLOR.r * 2.0 + (mid - 0.86) * 0.9 + (go.r - 0.8) * 0.25);
	float worn = smoothstep(1.15, 0.75, COLOR.r * 2.0) * (1.0 - road);

	vec3 color = mix(g, r, steep);
	color = mix(color, color * vec3(0.95, 0.80, 0.62), worn * 0.6);
	color = mix(color, d, road);
	vec3 orm = mix(mix(go, ro, steep), po, road);
	vec3 normal = mix(tri_normal(grass_n, gp, w, n, 0.8), tri_normal(rock_n, rp, w, n, 1.3), steep);
	normal = normalize(mix(normal, tri_normal(path_n, pp, w, n, 1.0), road));

	ALBEDO = color;
	ROUGHNESS = orm.g;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.35;
	SPECULAR = 0.3;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normal, 0.0)).xyz);
}
