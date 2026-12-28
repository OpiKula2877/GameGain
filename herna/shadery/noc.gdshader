shader_type sky;
// Noc nad městem: záře na obzoru, silueta sídliště se světly v oknech, měsíc, mraky a hvězdy.
// Bez TIME, jinak by se odlesky počítaly znovu v každém snímku.

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.045, 0.045, 0.17);
uniform vec3 middle : source_color = vec3(0.16, 0.12, 0.36);
uniform vec3 low : source_color = vec3(0.40, 0.17, 0.42);
uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.32);
uniform vec3 ground : source_color = vec3(0.15, 0.10, 0.23);
uniform vec3 moon_color : source_color = vec3(1.0, 0.93, 0.74);
uniform vec3 moon_dir = vec3(-0.335, 0.056, -0.94);
uniform float moon_size = 0.041;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// Řada domů kolem obzoru. Vrací (dům?, svítí okno?).
vec2 skyline(float turn, float h, float count, float low_h, float high_h, float seed) {
	float x = turn * count;
	float id = floor(x);
	float inside = fract(x);
	float tall = mix(low_h, high_h, pow(hash(vec3(id, seed, 1.0)), 1.6));
	float gap = step(0.04, inside) * step(inside, 0.80 + 0.2 * hash(vec3(id, seed, 2.0)));
	float house = gap * step(h, tall);
	vec2 cell = vec2(inside * 9.0, h * count * 1.9);
	vec2 q = abs(fract(cell) - 0.5);
	float pane = step(q.x, 0.27) * step(q.y, 0.30);
	float lit = step(0.70, hash(vec3(floor(cell), id + seed))) * step(h, tall - 0.004) * step(-0.09, h);
	return vec2(house, house * pane * lit);
}

void sky() {
	float h = EYEDIR.y;
	vec3 moon = normalize(moon_dir);
	float toward = max(dot(EYEDIR, moon), 0.0);
	vec3 c = mix(low, middle, smoothstep(0.0, 0.15, h));
	c = mix(c, top, smoothstep(0.09, 0.6, h));
	c += glow * 0.30 * exp(-max(h, 0.0) * 26.0);
	c += moon_color * (0.10 * pow(toward, 10.0) + 0.34 * pow(toward, 130.0));

	vec3 q = floor(EYEDIR * 150.0);
	float seed = hash(q);
	float star = step(0.9965, seed) * smoothstep(0.5, 0.05, length(fract(EYEDIR * 150.0) - 0.5));
	c += mix(vec3(0.75, 0.85, 1.3), vec3(1.3, 1.05, 0.8), hash(q + 5.0)) * star * smoothstep(0.03, 0.22, h)
			* (0.5 + 1.6 * hash(q + 3.0));

	// Měsíc s krátery a měkkým stínem na jedné straně.
	vec3 side = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
	vec2 m = vec2(dot(EYEDIR, side), dot(EYEDIR, cross(side, moon))) / moon_size;
	float r = length(m);
	if (r < 1.1 && toward > 0.5) {
		float sea = texture(clouds, m * 0.09 + 0.31).r;
		float spots = texture(clouds, m * 0.23 + 0.62).r;
		float shade = 0.84 + 3.2 * (sea - 0.86) + 1.6 * (spots - 0.86);
		shade *= mix(1.0, 0.62, smoothstep(0.35, 1.0, length(m - vec2(-0.32, 0.30)) * 0.8));
		c = mix(c, moon_color * 1.35 * shade, smoothstep(1.02, 0.97, r));
	}

	if (h > 0.01) {
		vec2 uv = EYEDIR.xz / (h + 0.18);
		float n = texture(clouds, uv * vec2(0.10, 0.17)).r * 0.55 + texture(clouds, uv * vec2(0.27, 0.41) + 0.3).r * 0.3
				+ texture(clouds, uv * 0.9 + 0.7).r * 0.15;
		float shape = smoothstep(0.865, 0.945, n) * smoothstep(0.02, 0.14, h);
		vec3 lit = mix(vec3(0.19, 0.14, 0.34), vec3(0.60, 0.33, 0.42), exp(-h * 7.0)) + moon_color * 0.55 * pow(toward, 14.0);
		c = mix(c, lit, shape * 0.62);
	}

	float turn = atan(EYEDIR.x, EYEDIR.z) / TAU + 0.5;
	vec2 back = skyline(turn, h, 128.0, 0.004, 0.040, 3.0);
	c = mix(c, vec3(0.17, 0.095, 0.27), back.x);
	c += vec3(1.0, 0.62, 0.28) * back.y * 0.75;
	vec2 front = skyline(turn + 0.0061, h, 83.0, -0.012, 0.022, 9.0);
	c = mix(c, vec3(0.085, 0.06, 0.17), front.x);
	c += vec3(1.0, 0.70, 0.34) * front.y * 1.1;
	COLOR = mix(c, ground, smoothstep(-0.03, -0.10, h));
}
