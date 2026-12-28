shader_type spatial;
render_mode cull_disabled;
// Inkoustová skvrna na papíře: souměrný kříženec dvou obrysů. turn ji promění v obrázky,
// levá půlka patří prvnímu hráči a pravá druhému.

uniform sampler2D shape_a : filter_linear, repeat_disable;
uniform sampler2D shape_b : filter_linear, repeat_disable;
// 1 vezme pravou půlku obrázku, -1 levou.
uniform float half_a = 1.0;
uniform float half_b = 1.0;
uniform float mixing = 0.6;
uniform float seed = 0.0;
// 0 prázdný papír, 1 celá skvrna
uniform float spread = 1.0;
uniform float turn = 0.0;
uniform sampler2D left_picture : source_color, filter_linear, repeat_disable;
uniform sampler2D right_picture : source_color, filter_linear, repeat_disable;
uniform float has_left = 0.0;
uniform float has_right = 0.0;
uniform vec3 left_tint : source_color = vec3(1.0, 0.54, 0.24);
uniform vec3 right_tint : source_color = vec3(0.31, 0.76, 0.85);

// Celočíselně, sinus dával sousedním políčkům v rohu různé hodnoty a kaňky měly hranaté kraje.
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 4096) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	return float((n * 2654435769u) >> 8u) / 16777215.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.3) * 0.28 + noise(p * 4.3 + 3.1) * 0.15 + noise(p * 9.0 + 1.7) * 0.07;
}

// Rozmazaný obrys, aby hrany držely pohromadě jako tuš a ne jako výstřižek.
float body(sampler2D shape, vec2 uv, float r) {
	float sum = texture(shape, uv).a * 2.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		sum += texture(shape, uv + vec2(cos(a), sin(a)) * r).a;
	}
	return sum / 10.0;
}

void fragment() {
	// Obrázek zabírá prostředních 80 % papíru.
	vec2 at = (UV - 0.5) / 0.8;
	float x = abs(at.x);
	vec2 fold = vec2(x, at.y);
	vec2 drift = vec2(cloud(fold * 5.0 + seed), cloud(fold * 5.0 + seed + 20.0)) - 0.5;
	vec2 bent = fold + drift * 0.05;
	float inside = step(max(abs(at.x), abs(at.y)), 0.56);
	float a = body(shape_a, vec2(0.5 + max(bent.x, 0.0) * half_a, 0.5 + bent.y), 0.022) * inside;
	float b = body(shape_b, vec2(0.5 + max(bent.x, 0.0) * half_b, 0.5 + bent.y), 0.022) * inside;
	float grain = cloud(fold * 7.0 + seed * 1.7) - 0.5;
	float level = a * mixing + b * (1.0 - mixing) + grain * 0.62 * step(0.02, a + b);
	level += (spread - 1.0) * (0.6 + 1.4 * length(at));
	float ink = smoothstep(0.44, 0.50, level);
	// Kapky okolo.
	vec2 cell = fold * 17.0;
	vec2 id = floor(cell);
	float drop = step(0.86, hash(id + floor(seed))) * smoothstep(0.62, 0.3, length(fold)) * step(0.98, spread);
	float size = 0.1 + 0.26 * hash(id + 5.0);
	ink = max(ink, drop * smoothstep(size, size - 0.08, length(fract(cell) - 0.5 - 0.3 * (vec2(hash(id + 9.0), hash(id + 13.0)) - 0.5))));

	float fibre = noise(UV * vec2(260.0, 90.0)) * 0.05 + cloud(UV * 6.0) * 0.07;
	vec3 paper = vec3(0.86, 0.80, 0.66) - fibre;
	paper *= 1.0 - 0.10 * smoothstep(0.02, 0.0, abs(UV.x - 0.5));
	float wash = cloud(fold * 4.0 + seed * 2.3);
	vec3 dark = mix(vec3(0.02, 0.014, 0.05), vec3(0.22, 0.015, 0.04), smoothstep(0.52, 0.66, wash));
	// Tuš se sráží u kraje a uprostřed prosvítá.
	dark = mix(dark, dark * 1.9 + 0.02, smoothstep(0.55, 0.95, level) * 0.6);
	vec3 blot = mix(paper, dark, ink * 0.97);

	float mine = step(0.5, UV.x);
	// Obrázek sjede kousek níž, nahoře přes papír leží verdikt.
	vec2 full = at + vec2(0.5, 0.43);
	float whole = step(abs(full.x - 0.5), 0.5) * step(abs(full.y - 0.5), 0.5);
	vec4 seen = mix(texture(left_picture, full) * has_left, texture(right_picture, full) * has_right, mine) * whole;
	vec3 halo = mix(paper, mix(left_tint, right_tint, mine) * 0.85, 0.30 + 0.2 * cloud(UV * 5.0 + 3.0));
	vec3 answer = mix(halo, seen.rgb * 0.9, seen.a);
	answer *= 1.0 - 0.45 * smoothstep(0.006, 0.0, abs(UV.x - 0.5)) * step(0.01, abs(has_left - has_right) + length(left_tint - right_tint));
	// Proměna postupuje po kaňkách, ne najednou.
	float front = smoothstep(-0.08, 0.08, turn * 1.3 - 0.15 - cloud(UV * 7.0 + seed));
	ALBEDO = mix(blot, answer, front);
	ROUGHNESS = mix(0.95, 0.35, ink * (1.0 - front));
	SPECULAR = 0.3;
}
