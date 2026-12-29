shader_type spatial;
// Vodorovný povrch po dešti: textura podle souřadnic světa nebo podle UV a v prohlubních louže.

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D large : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float repeat = 0.4;
uniform bool by_uv = false;
// 0 sucho, 1 samá louže
uniform float wet = 0.4;

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = by_uv ? UV * repeat : pos.xz * repeat;
	vec3 color = texture(color_map, uv).rgb * tint;
	vec3 orm = texture(orm_map, uv).rgb;
	float big = texture(large, pos.xz * 0.043 + 0.17).r * 0.65 + texture(large, pos.xz * 0.13).r * 0.35;
	float height = texture(color_map, uv).g;
	float level = mix(0.76, 0.95, wet);
	float puddle = smoothstep(level + 0.008, level - 0.012, big + (height - 0.6) * 0.03) * step(0.001, wet);
	// V dálce by louže vypadaly jako maskáče.
	float near = 1.0 - smoothstep(16.0, 30.0, length(pos.xz));
	puddle *= near;
	float damp = smoothstep(level + 0.05, level, big) * step(0.001, wet) * near;
	color *= mix(vec3(0.95, 0.95, 0.99), vec3(1.06, 1.03, 1.0), smoothstep(0.78, 0.94, big));
	color = mix(color, tint * 0.42, smoothstep(24.0, 52.0, length(pos.xz)));
	ALBEDO = color * mix(1.0, 0.62, max(damp * 0.7, puddle));
	ROUGHNESS = mix(mix(orm.g, 0.42, damp), 0.2, puddle);
	SPECULAR = mix(0.35, 0.55, puddle);
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.3;
	vec3 n = texture(normal_map, uv).xyz;
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), puddle);
	NORMAL_MAP_DEPTH = 1.0;
}
