shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Vysoká tráva, která po posekání klesne a dostane barvu toho, kdo ji posekal.

uniform sampler2D lawn : filter_linear, repeat_disable, hint_default_black;
uniform vec2 size = vec2(13.0, 7.5);
uniform vec3 mine : source_color = vec3(1.0, 0.54, 0.24);
uniform vec3 yours : source_color = vec3(0.31, 0.76, 0.85);
uniform vec3 root : source_color = vec3(0.07, 0.17, 0.05);
uniform vec3 tip : source_color = vec3(0.52, 0.66, 0.20);
varying vec3 tint;
varying float cut;
varying vec3 owner;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 who = textureLod(lawn, foot.xz / size + 0.5, 0.0).rg;
	cut = smoothstep(0.35, 0.65, max(who.r, who.g));
	owner = who.r > who.g ? mine : yours;
	VERTEX.y *= mix(2.3, 0.4, cut);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.6 + world.x * 0.55 + world.z * 0.35) + 0.5 * sin(TIME * 3.7 + world.x * 1.9);
	float bend = UV.y * UV.y * 0.09 * wind * (1.0 - cut);
	VERTEX.xz += (inverse(MODEL_MATRIX) * vec4(bend, 0.0, bend * 0.6, 0.0)).xz;
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec3 grass = mix(root, tip, UV.y) * tint;
	ALBEDO = mix(grass, owner * (0.55 + 0.4 * UV.y), cut * 0.9);
	ROUGHNESS = 0.85;
	BACKLIGHT = tip * tint * 0.3 * UV.y * (1.0 - cut);
	AO = mix(0.45, 1.0, UV.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
