class_name BabkaOknoYard
extends Node3D
## Dvorek starého činžáku za rozbřesku. Vlevo křoví, vpravo vchod, nad tím vším babčino okno.

const HOUSE_Z := -1.2
## Střed babčina parapetu.
const SILL := Vector3(0.6, 3.45, HOUSE_Z)
const DOOR := Vector3(6.6, 0.24, HOUSE_Z)
const FROM := -5.9
## Oba chodníčky. Zadní patří prvnímu hráči.
const LANES: Array[float] = [0.75, 2.75]
## Od kterého kusu cesty se zahýbá ke dveřím.
const BEND := 0.84

const HAZE := Color("cfd3b4")


func _init() -> void:
	_dawn()
	_ground()
	_house()
	_props()


## Místo hráče p po cestě, part 0 až 1.
static func way(p: int, part: float) -> Vector3:
	var turn := smoothstep(BEND, 1.0, part)
	return Vector3(lerpf(FROM, DOOR.x, part), 0.24 * smoothstep(0.96, 1.0, part), lerpf(LANES[p], HOUSE_Z + 0.75, turn))


func _dawn() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Look.sky()
	var paint: ShaderMaterial = env.sky.sky_material
	for spec: Array in [["top", "8fb8b0"], ["middle", "c9d2ae"], ["low", "ffdf9c"], ["glow", "fff0b8"], ["ground", "b7b98c"]]:
		paint.set_shader_parameter(spec[0], Color(spec[1]))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4d2b8")
	env.ambient_light_energy = 0.4
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = HAZE
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.3
	Look._finish(env)
	env.glow_intensity = 0.4
	Look._add_environment(self, env)
	# Slunce leze zpoza rohu nízko zleva, takže všechno vrhá dlouhé stíny.
	for spec: Array in [[Vector3(-0.9, 0.5, 0.62), "ffc987", 1.55, true], [Vector3(0.5, 0.7, 0.8), "bfe0d6", 0.45, false]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = Color(spec[1])
		sun.light_energy = spec[2]
		sun.shadow_enabled = spec[3]
		sun.shadow_blur = 1.6
		sun.directional_shadow_max_distance = 32.0
		sun.look_at_from_position(spec[0], Vector3.ZERO)
		add_child(sun)


func _ground() -> void:
	Look.plate(self, "trava", Vector2(60, 40), 0.45, Color(0.56, 0.72, 0.34))
	for p in 2:
		_strip("dlazba", Vector2(14.6, 1.15), Vector3(-0.6, 0.012 + 0.004 * p, LANES[p]), 0.5, Color(0.86, 0.72, 0.54))
	_strip("dlazba", Vector2(3.0, 5.4), Vector3(6.6, 0.026, 1.5), 0.5, Color(0.90, 0.76, 0.58))
	_strip("blato", Vector2(13.6, 0.8), Vector3(-1.6, 0.01, HOUSE_Z + 0.55), 0.8, Color(0.52, 0.38, 0.26))
	var fog := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(34, 16)
	fog.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = load("res://herna/shadery/mlha.gdshader")
	paint.set_shader_parameter("noise", Look.texture("omitka", "barva"))
	paint.set_shader_parameter("color", Color("f2ecd2"))
	paint.set_shader_parameter("thick", 0.55)
	fog.material_override = paint
	fog.position = Vector3(0, 0.32, 1.5)
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fog)


func _strip(texture: String, size: Vector2, pos: Vector3, repeat: float, color: Color) -> void:
	Look.plate(self, texture, size, repeat, color).position = pos


func _house() -> void:
	Look.add(self, "babka_okno_dum", Vector3(0, 0, HOUSE_Z))
	var l := OmniLight3D.new()
	l.position = DOOR + Vector3(0, 1.7, 0.9)
	l.light_color = Color("ffc46a")
	l.light_energy = 2.2
	l.omni_range = 3.6
	add_child(l)


func _props() -> void:
	for spec: Array in [["ker", -8.9, 1.9, 0.3, 2.5], ["ker", -8.4, 3.7, 1.7, 2.2], ["ker", -9.6, 0.2, 2.4, 2.6], ["ker", -8.0, -0.4, 0.9, 1.5],
			["trpaslik", -4.4, -0.55, 0.2, 1.0], ["trpaslik", 3.6, -0.55, -0.25, 1.0], ["zahon", -1.9, -0.72, 0.0, 0.42], ["lavicka", 1.5, 0.05, 0.0, 1.25],
			["popelnice", 9.0, -0.3, -0.1, 1.2], ["strom", -11.6, -0.6, 0.0, 2.2], ["strom", 13.0, -2.6, 0.8, 2.7], ["strom", 16.6, -5.0, 2.0, 3.0], ["ker", 11.4, -0.9, 0.5, 1.9], ["plot", 13.6, -1.0, 0.0, 1.5], ["panelak", 24.0, -19.0, -0.4, 2.6], ["kvetinac", 5.2, -0.6, 0.0, 1.2]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[3], spec[4])
