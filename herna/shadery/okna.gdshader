shader_type spatial;
// Okna paneláku. Každé okno je jeden čtverec MultiMesh:
// INSTANCE_CUSTOM = (náhoda, jak často svítí, druh: 0 lampa, 1 televize, 2 růžová párty, vždy zhasnuté/rozsvícené).

varying flat vec4 room;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	room = INSTANCE_CUSTOM;
}

void fragment() {
	// Soused chodí po bytě: v pravidelných úsecích se rozhodne, jestli se svítí.
	float period = 11.0 + 23.0 * hash(room.x * 7.0);
	float when = TIME / period + room.x * 17.0;
	float before = step(hash(floor(when) - 1.0 + room.x * 311.0), room.y);
	float now = step(hash(floor(when) + room.x * 311.0), room.y);
	float on = mix(before, now, smoothstep(0.0, 0.012, fract(when)));

	vec3 warm = mix(vec3(1.0, 0.56, 0.20), vec3(1.0, 0.80, 0.46), hash(room.x * 13.0));
	if (room.z > 1.5) {
		warm = 0.5 + 0.5 * cos(TIME * 1.3 + room.x * 9.0 + vec3(0.0, 2.1, 4.2));
		warm = mix(vec3(1.0, 0.2, 0.7), warm, 0.55);
	} else if (room.z > 0.5) {
		float beat = floor(TIME * 5.0 + room.x * 50.0);
		warm = vec3(0.30, 0.55, 1.0) * (0.55 + 0.55 * hash(beat + room.x));
	}
	vec2 uv = UV;
	// Lustr, záclony po stranách a tmavší spodek pokoje.
	float bulb = exp(-9.0 * length((uv - vec2(0.35 + 0.3 * hash(room.x * 3.0), 0.12)) * vec2(1.0, 1.3)));
	float drape = smoothstep(0.20 + 0.10 * hash(room.x * 5.0), 0.12, min(uv.x, 1.0 - uv.x));
	float folds = 0.72 + 0.28 * sin(uv.x * 95.0);
	vec3 light = warm * (0.50 + 1.2 * bulb) * mix(1.0, 0.62, uv.y);
	vec3 cloth = mix(vec3(0.9, 0.35, 0.30), vec3(0.35, 0.65, 0.70), hash(room.x * 23.0));
	light = mix(light, light * cloth * folds * 1.1, drape * 0.85);

	ALBEDO = mix(vec3(0.035, 0.045, 0.10), warm * 0.25, on);
	EMISSION = light * on * 1.55 + vec3(0.035, 0.05, 0.13) * (1.0 - on) * (1.4 - uv.y);
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
