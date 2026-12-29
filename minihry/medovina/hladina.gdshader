shader_type spatial;
render_mode cull_disabled;
// Medovina jen do výšky hladiny. Zadní stěny prosvítají řezem, a tak vypadají jako vršek s pěnou.
uniform float level = 1.0;
uniform float foam = 0.1;
uniform float stir = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float top = level + (0.012 + 0.03 * stir) * sin(at.x * 7.0 + TIME * 6.0) * cos(at.z * 6.0 + TIME * 5.0);
	if (at.y > top) {
		discard;
	}
	vec3 mead = mix(vec3(0.72, 0.26, 0.02), vec3(1.0, 0.58, 0.08), smoothstep(0.4, 3.0, at.y));
	vec3 froth = vec3(1.0, 0.93, 0.76);
	float bubble = step(0.965, fract(sin(dot(floor(vec2(at.x * 11.0, (at.y - TIME * 0.35) * 11.0)), vec2(12.9, 78.2))) * 43758.5));
	bool head = !FRONT_FACING || at.y > top - foam - 0.03 * sin(at.x * 13.0);
	ALBEDO = head ? froth : mead + bubble * 0.25;
	EMISSION = head ? froth * 0.22 : mead * 0.35;
	ROUGHNESS = head ? 0.9 : 0.12;
	if (!FRONT_FACING) {
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	}
}
