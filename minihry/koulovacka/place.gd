class_name KoulovackaPlace
## Zasněžený dvůr za stánkem se svařákem: potok s ledem, plot, smrky, sněhulák a padající sníh.

const FANS: Array[Vector3] = [Vector3(-3.3, 0.25, -5.1), Vector3(3.3, 0.25, -5.1), Vector3(-4.9, 0.25, -5.2), Vector3(4.9, 0.25, -5.2)]
## Sníh ve stínu je modrý, jinak by na něm koule nebyly vidět.
const SNOW := Color(0.50, 0.58, 0.77)


static func build(scene: SceneScreen) -> void:
	var world := scene.world
	Look.add_night(world, 0.004)
	Look.plate(world, "omitka", Vector2(60, 44), 0.5, SNOW)
	Look.add(world, "koulovacka_led", Vector3(0, 0.02, 0))
	Look.add(world, "koulovacka_bouda", Vector3(0, 0, -5.4), 0.0, 1.05)
	_fence(world)
	_trees(world)
	Look.add(world, "koulovacka_snehulak", Vector3(-6.9, 0, -5.35), 0.35, 1.05)
	Look.add(world, "kachna", Vector3(0.1, 0.05, -3.5), 0.6, 0.9)
	_tracks(world)
	world.add_child(_snowfall())
	_light(scene)


static func _fence(world: Node3D) -> void:
	for i in 6:
		Look.add(world, "koulovacka_plot", Vector3(-6.0 + i * 2.4, 0, -4.4))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			Look.add(world, "koulovacka_plot", Vector3(side * 7.75, 0, -3.1 + i * 2.4), side * PI / 2.0)
	# Vpředu je jen nízká závěj, plot by zakrýval hráče.
	for i in 7:
		Look.add(world, "koulovacka_zavej", Vector3(-8.1 + i * 2.7, -0.06, 4.6 + 0.15 * (i % 2)), PI * (i % 2), 1.1)


static func _trees(world: Node3D) -> void:
	for spec: Array in [[-9.3, -4.6, 1.15], [-10.6, -1.8, 1.35], [-9.4, 1.4, 1.0], [-10.4, 4.0, 1.2], [9.2, -4.9, 1.25], [10.4, -2.2, 1.1], [9.4, 0.9, 1.05],
			[10.6, 3.6, 1.3], [-3.4, -8.4, 1.2], [3.6, -8.2, 1.3], [-6.6, -8.0, 1.35], [6.7, -7.6, 1.15]]:
		Look.add(world, "koulovacka_smrk", Vector3(spec[0], 0, spec[1]), spec[0] * 1.3, spec[2])


## Vyšlapané šlápoty, ať plocha není sterilní.
static func _tracks(world: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var steps := MultiMesh.new()
	steps.transform_format = MultiMesh.TRANSFORM_3D
	steps.mesh = Shapes.cone(0.1, 0.09, 0.01)
	steps.instance_count = 240
	for walk in 12:
		var at := Vector2((-1.0 if walk % 2 == 0 else 1.0) * random.randf_range(1.6, 6.4), random.randf_range(-3.2, 3.2))
		var way := random.randf() * TAU
		for i in 20:
			way += random.randf_range(-0.35, 0.35)
			at += Vector2.from_angle(way) * 0.3
			if absf(at.x) < 1.2 or absf(at.x) > 7.0 or absf(at.y) > 3.7:
				way += PI * 0.6
				at = Vector2(signf(at.x) * clampf(absf(at.x), 1.2, 7.0), clampf(at.y, -3.7, 3.7))
			var foot := at + Vector2.from_angle(way + PI / 2.0) * (0.09 if i % 2 == 0 else -0.09)
			steps.set_instance_transform(walk * 20 + i, Transform3D(Basis(Vector3.UP, -way).scaled_local(Vector3(1.5, 1, 0.9)), Vector3(foot.x, 0.006, foot.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = steps
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.36, 0.44, 0.68)
	paint.roughness = 1.0
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)


static func _snowfall() -> GPUParticles3D:
	var flakes := Look.fireflies(260, Vector3(11, 4.5, 7))
	var move := flakes.process_material as ParticleProcessMaterial
	move.gravity = Vector3(0.05, -0.16, 0.0)
	move.initial_velocity_min = 0.3
	move.initial_velocity_max = 0.6
	move.direction = Vector3.DOWN
	move.spread = 25.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
	(move.color_ramp as GradientTexture1D).gradient = fade
	flakes.position = Vector3(0, 4.5, 0)
	return flakes


static func _light(scene: SceneScreen) -> void:
	for side: float in [-1.0, 1.0]:
		scene.spot(Vector3(side * 8.5, 9.0, 4.5), Vector3(side * 3.0, 0, 0), Color("ffe3b8"), 2.6, 46.0, side < 0.0)
		scene.lamp(Vector3(side * 5.6, 2.4, -4.6), Color("ffb45e"), 1.5, 5.0)
	scene.lamp(Vector3(0, 1.7, -4.4), Color("ffa84a"), 2.4, 5.5)
