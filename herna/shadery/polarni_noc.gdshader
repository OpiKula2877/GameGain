shader_type sky;
// Polární noc nad fjordem: hvězdy, odlesk záře nad obzorem a řídké mraky.
// Bez TIME, jinak by se odlesky počítaly znovu v každém snímku. Vlnící se závoje jsou zvlášť.

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.02, 0.05, 0.16);
uniform vec3 middle : source_color = vec3(0.05, 0.17, 0.32);
uniform vec3 low : source_color = vec3(0.16, 0.42, 0.50);
uniform vec3 aurora : source_color = vec3(0.20, 0.95, 0.62);
uniform vec3 ground : source_color = vec3(0.06, 0.18, 0.25);

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(low, middle, smoothstep(0.0, 0.16, h));
	c = mix(c, top, smoothstep(0.12, 0.6, h));
	c += aurora * 0.16 * exp(-pow((h - 0.16) * 7.0, 2.0)) * (0.55 - 0.45 * EYEDIR.z);
	vec3 q = floor(EYEDIR * 150.0);
	float star = step(0.9955, hash(q)) * smoothstep(0.5, 0.05, length(fract(EYEDIR * 150.0) - 0.5));
	c += mix(vec3(0.7, 0.9, 1.3), vec3(1.2, 1.1, 0.9), hash(q + 5.0)) * star * smoothstep(0.03, 0.22, h) * (0.5 + 1.8 * hash(q + 3.0));
	if (h > 0.01) {
		vec2 uv = EYEDIR.xz / (h + 0.2);
		float n = texture(clouds, uv * vec2(0.11, 0.19)).r * 0.6 + texture(clouds, uv * vec2(0.31, 0.47) + 0.3).r * 0.4;
		float shape = smoothstep(0.87, 0.95, n) * smoothstep(0.02, 0.14, h) * smoothstep(0.7, 0.2, h);
		c = mix(c, vec3(0.10, 0.24, 0.34), shape * 0.55);
	}
	COLOR = mix(c, ground, smoothstep(0.0, -0.10, h));
}
