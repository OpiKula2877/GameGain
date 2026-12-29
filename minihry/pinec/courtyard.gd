class_name PinecYard
extends Node3D
## Dvůr mezi paneláky v babím létě: nízké slunce, kaštany a listí, které nikdo nehrabe.

const HOUSE_Z := -8.6
## Kde stojí diváci.
const FANS: Array[Vector3] = [Vector3(-3.3, 0, -4.1), Vector3(-1.35, 0, -4.5), Vector3(1.35, 0, -4.5), Vector3(3.3, 0, -4.1)]
## [model, x, z, natočení, velikost]
const THINGS := [
	["lavicka", -5.6, -4.7, 0.25, 1.25], ["lavicka", 5.6, -4.7, -0.25, 1.25],
	["pinec_kastan", -8.6, -3.6, 0.0, 1.9], ["pinec_kastan", 9.0, -4.2, 2.1, 2.0], ["pinec_kastan", -10.4, 1.4, 4.0, 1.7],
	["pinec_kastan", 10.8, 0.9, 1.1, 1.75],
	["ker", -4.5, -7.6, 0.0, 1.0], ["ker", 4.4, -7.6, 1.0, 1.05], ["ker", -11.6, -6.4, 2.0, 1.2], ["ker", 11.8, -6.8, 0.6, 1.2],
	["popelnice", 7.3, -6.9, 0.2, 1.15], ["popelnice", 8.4, -6.9, -0.1, 1.15], ["kocka", -6.9, 3.0, 0.9, 1.2],
	["klepadlo", -7.2, -6.9, 0.1, 1.1], ["houpacka", 12.6, -3.0, -0.7, 1.0]]
const LEAVES: Array[Color] = [Color("e8921c"), Color("d9541a"), Color("f0b93a"), Color("a8561e")]


func _init() -> void:
	_light()
	_ground()
	for i in 4:
		Look.add(self, "pinec_dum", Vector3(-12.0 + i * 8.0, 0, HOUSE_Z))
	for t: Array in THINGS:
		Look.add(self, t[0], Vector3(t[1], 0, t[2]), t[3], t[4])
	Look.add(self, "pinec_magnetak", Vector3(5.7, 0.52, -4.72), -0.25, 0.85)
	_leaves_on_the_ground()
	add_child(_falling())


func _light() -> void:
	var colors := ProceduralSkyMaterial.new()
	colors.sky_top_color = Color("4f93c4")
	colors.sky_horizon_color = Color("ffe0ae")
	colors.ground_horizon_color = Color("ffe0ae")
	colors.ground_bottom_color = Color("a07a50")
	var sky := Sky.new()
	sky.sky_material = colors
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8cdb4")
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Look._finish(env)
	env.glow_intensity = 0.35
	Look._add_environment(self, env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd096")
	sun.light_energy = 1.95
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.directional_shadow_max_distance = 42.0
	sun.look_at_from_position(Vector3(-0.85, 0.72, 0.62), Vector3.ZERO)
	add_child(sun)


func _ground() -> void:
	Look.plate(self, "trava", Vector2(70, 40), 0.42, Color(1.05, 0.95, 0.50)).position.y = -0.03
	var court := Look.plate(self, "dlazba", Vector2(13.2, 8.6), 0.5, Color(0.84, 0.72, 0.62))
	court.position = Vector3(0, 0.0, 0.2)
	var path := Look.plate(self, "dlazba", Vector2(2.6, 5.0), 0.5, Color(0.80, 0.68, 0.58))
	path.position = Vector3(-4.0, -0.01, -6.2)
	var second := Look.plate(self, "dlazba", Vector2(2.6, 5.0), 0.5, Color(0.80, 0.68, 0.58))
	second.position = Vector3(4.0, -0.01, -6.2)
	var curb := Look.world_surface("beton", 0.5, Color(0.86, 0.74, 0.62))
	for spec: Array in [[Vector3(13.4, 0.12, 0.16), Vector3(0, 0.03, -4.12)], [Vector3(0.16, 0.12, 8.6), Vector3(-6.62, 0.03, 0.2)],
			[Vector3(0.16, 0.12, 8.6), Vector3(6.62, 0.03, 0.2)]]:
		var node := MeshInstance3D.new()
		node.mesh = Shapes.box(spec[0])
		node.material_override = curb
		node.position = spec[1]
		add_child(node)


## Listí rozfoukané po dvoře. Jeden MultiMesh, ať to nic nestojí.
func _leaves_on_the_ground() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	var leaf := Shapes.ball(0.5, 0.16)
	leaf.radial_segments = 7
	leaf.rings = 3
	leaf.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = leaf
	many.instance_count = 420
	for i in many.instance_count:
		# Nejvíc ho leží u krajů, pod stolem a v rozích.
		var at := Vector3(random.randf_range(-13, 13), 0.015, random.randf_range(-7.6, 5.0))
		if absf(at.x) < 6.0 and random.randf() < 0.6:
			at.x = signf(at.x) * random.randf_range(5.6, 7.4)
		var size := random.randf_range(0.12, 0.24)
		var turn := Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, random.randf_range(-0.25, 0.25))
		many.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(size, size, size * 0.62)), at))
		many.set_instance_color(i, LEAVES[random.randi() % LEAVES.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _falling() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 34
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.position = Vector3(0, 6.5, -2.0)
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(12, 0.5, 4.5)
	move.direction = Vector3(0.6, -1, 0.1)
	move.initial_velocity_min = 0.5
	move.initial_velocity_max = 0.9
	move.gravity = Vector3(0.05, -0.06, 0)
	move.angle_min = 0.0
	move.angle_max = 360.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.7
	move.particle_flag_rotate_y = true
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pick.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 0.85])
	pick.colors = PackedColorArray(LEAVES)
	move.color_initial_ramp = GradientTexture1D.new()
	(move.color_initial_ramp as GradientTexture1D).gradient = pick
	p.process_material = move
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var leaf := Shapes.ball(0.1, 0.3)
	leaf.radial_segments = 7
	leaf.rings = 3
	leaf.material = paint
	p.draw_pass_1 = leaf
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-14, -8, -6), Vector3(28, 10, 12))
	return p
