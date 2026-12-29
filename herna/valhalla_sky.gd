class_name ValhallaSky
extends Node3D
## Polární noc: obloha s hvězdami, vlnící se záře, hory a mlha nad fjordem. Používá ji mapa i minihra.

const WATER := -2.0


func _init(with_fjord := true) -> void:
	_environment()
	_lights()
	_aurora()
	if with_fjord:
		_fjord()


func _environment() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/polarni_noc.gdshader")
	mat.set_shader_parameter("clouds", Look.texture("omitka", "barva"))
	var sky := Sky.new()
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6f9fd0")
	env.ambient_light_energy = 0.5
	env.ambient_light_sky_contribution = 0.1
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("1d4a62")
	env.fog_density = 0.0055
	env.fog_sky_affect = 0.0
	Look._finish(env)
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	Look._add_environment(self, env)


func _lights() -> void:
	# Měsíc svítí divákovi přes rameno, záře barví obrysy zezadu.
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("cfe4ff")
	moon.light_energy = 0.95
	moon.light_angular_distance = 0.8
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	moon.directional_shadow_max_distance = 60.0
	moon.look_at_from_position(Vector3(0.6, 0.85, 0.55), Vector3.ZERO)
	add_child(moon)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("5dffc0")
	rim.light_energy = 0.5
	rim.light_specular = 0.3
	rim.look_at_from_position(Vector3(-0.5, 0.45, -0.8), Vector3.ZERO)
	add_child(rim)


## Tři závoje v různé dálce. Hýbe s nimi jen shader.
func _aurora() -> void:
	var shader: Shader = load("res://herna/shadery/polarni_zare.gdshader")
	for v: Array in [[-105.0, 20.0, 34.0, 0.0, Color("38ff9c"), Color("3aa8ff"), 0.5],
			[-125.0, 30.0, 40.0, 2.4, Color("2bf0c8"), Color("b04cff"), 0.42],
			[-90.0, 36.0, 22.0, 5.1, Color("62ff7a"), Color("22c8e8"), 0.25]]:
		var curtain := PlaneMesh.new()
		curtain.orientation = PlaneMesh.FACE_Z
		curtain.size = Vector2(260, v[2])
		curtain.subdivide_width = 90
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("noise", Look.texture("omitka", "barva"))
		mat.set_shader_parameter("low", v[4])
		mat.set_shader_parameter("high", v[5])
		mat.set_shader_parameter("shift", v[3])
		mat.set_shader_parameter("power", v[6])
		var node := MeshInstance3D.new()
		node.mesh = curtain
		node.material_override = mat
		node.position = Vector3(0, v[1] + v[2] / 2.0 - 8.0, v[0])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 40.0
		node.set_meta("glow", true)
		add_child(node)


func _fjord() -> void:
	var water := PlaneMesh.new()
	water.size = Vector2(400, 300)
	var sea := StandardMaterial3D.new()
	sea.albedo_color = Color("0d3a4c")
	sea.roughness = 0.12
	sea.metallic_specular = 0.7
	sea.uv1_triplanar = true
	sea.uv1_world_triplanar = true
	sea.uv1_scale = Vector3.ONE * 0.09
	sea.normal_enabled = true
	sea.normal_texture = Look.texture("omitka", "normal")
	sea.normal_scale = 0.5
	var node := MeshInstance3D.new()
	node.mesh = water
	node.material_override = sea
	node.position = Vector3(0, WATER, -60)
	add_child(node)
	for m: Array in [[-62, -70, 40, 27, 0.4], [-34, -88, 34, 31, 2.1], [58, -72, 42, 30, 3.0], [30, -95, 36, 26, 5.0],
			[-88, -48, 40, 24, 1.2], [90, -44, 42, 25, 4.0], [-2, -112, 46, 24, 0.9], [-60, -14, 24, 13, 3.6], [62, -10, 26, 14, 5.5]]:
		var peak := Look.shadowless(Look.add(self, "valhala_hora", Vector3(m[0], WATER - 1.5, m[1]), m[4]))
		peak.scale = Vector3(m[2] * 0.75, m[3], m[2] * 0.75)
	_mist(Vector3(0, WATER + 1.0, -20), Vector2(220, 130), 0.75)
	_mist(Vector3(0, WATER + 2.1, -30), Vector2(220, 120), 0.45)


## Plovoucí vrstva mlhy, u věcí měkce mizí.
func _mist(at: Vector3, size: Vector2, thick: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/mlha.gdshader")
	mat.set_shader_parameter("noise", Look.texture("omitka", "barva"))
	mat.set_shader_parameter("thick", thick)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("glow", true)
	add_child(node)
