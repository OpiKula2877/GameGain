shader_type sky;
// Soumrak: přechod barev, záře slunce, mraky a hvězdy.

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.08, 0.10, 0.32);
uniform vec3 middle : source_color = vec3(0.42, 0.36, 0.66);
uniform vec3 low : source_color = vec3(1.0, 0.58, 0.46);
uniform vec3 glow : source_color = vec3(1.0, 0.72, 0.38);
uniform vec3 ground : source_color = vec3(0.16, 0.12, 0.20);
uniform vec3 sun_dir = vec3(-0.62, 0.20, -0.76);

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	float h = EYEDIR.y;
	vec3 sun = normalize(sun_dir);
	float near = max(dot(EYEDIR, sun), 0.0);
	vec3 c = mix(low, middle, smoothstep(0.0, 0.24, h));
	c = mix(c, top, smoothstep(0.22, 0.85, h));
	c += glow * (0.55 * pow(near, 6.0) + 0.9 * pow(near, 60.0)) * smoothstep(-0.1, 0.1, h);
	c += glow * 6.0 * smoothstep(0.9988, 0.9994, dot(EYEDIR, sun));
	if (h > 0.02) {
		vec2 uv = EYEDIR.xz / (h + 0.22);
		float n = texture(clouds, uv * 0.16).r * 0.55 + texture(clouds, uv * 0.37 + 0.3).r * 0.3
				+ texture(clouds, uv * 0.9 + 0.7).r * 0.15;
		float shape = smoothstep(0.845, 0.93, n) * smoothstep(0.02, 0.16, h);
		vec3 lit = mix(vec3(0.62, 0.32, 0.52), vec3(1.25, 0.72, 0.52), pow(near, 2.0) * 0.8 + 0.25 * (1.0 - h));
		c = mix(c, lit, shape * 0.75);
		vec3 q = floor(EYEDIR * 170.0);
		float star = step(0.9975, hash(q)) * smoothstep(0.55, 0.1, length(fract(EYEDIR * 170.0) - 0.5));
		c += vec3(0.9, 0.9, 1.2) * star * smoothstep(0.25, 0.7, h) * (1.0 - shape) * (0.5 + hash(q + 3.0));
	}
	COLOR = mix(c, ground, smoothstep(0.0, -0.12, h));
}
