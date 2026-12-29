shader_type spatial;
// Lesklé kachličky podle souřadnic světa: dvě barvy, spáry a každá kachlička trochu jiná.

uniform vec3 color_a : source_color = vec3(0.7, 0.9, 0.84);
uniform vec3 color_b : source_color = vec3(0.98, 0.96, 0.9);
uniform vec3 grout : source_color = vec3(0.93, 0.93, 0.9);
uniform float tile = 0.6;
uniform float gloss = 0.16;
/// Pruh jiné barvy ve výšce band, šířka jedné kachličky.
uniform vec3 band_color : source_color = vec3(0.98, 0.55, 0.62);
uniform float band = -99.0;

varying vec3 pos;
varying vec3 face;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(normalize(mat3(MODEL_MATRIX) * NORMAL));
}

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = face.y > 0.5 ? pos.xz : (face.x > 0.5 ? pos.zy : pos.xy);
	p /= tile;
	vec2 cell = floor(p);
	vec2 in_tile = fract(p) - 0.5;
	float edge = max(abs(in_tile.x), abs(in_tile.y));
	float soft = fwidth(p.x) + fwidth(p.y);
	float joint = smoothstep(0.468 - soft, 0.478 + soft, edge);
	bool odd = mod(cell.x + cell.y, 2.0) > 0.5;
	vec3 color = odd ? color_a : color_b;
	if (face.y < 0.5 && abs(cell.y - floor(band / tile)) < 0.5) {
		color = odd ? band_color : mix(band_color, vec3(1.0), 0.25);
	}
	color *= 0.94 + 0.1 * chance(cell);
	ALBEDO = mix(color, grout * 0.82, joint);
	ROUGHNESS = mix(gloss + 0.1 * chance(cell + 7.0), 0.9, joint);
	SPECULAR = 0.5;
}
