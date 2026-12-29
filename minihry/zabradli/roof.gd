class_name ZabradliRoof
extends Node3D
## Střecha věžáku za větrného poledne: zábradlí, prádlo, větrný rukáv, dvě hromady matrací na terase
## a hluboko dole sídliště. Vítr hýbe vším naráz, takže je vidět, odkud přijde další poryv.

const DECK := -1.1
const TERRACE := -3.2
const GROUND := -19.0
const PILE_Z := 2.3
const LAYERS := 5
const CLOTHS := [[-4.75, 1.0, 1.35, "ffffff", "8fd0ff", 4.0], [-3.62, 0.7, 0.95, "ff6f91", "ffd6e0", 0.0],
		[-1.75, 1.15, 1.45, "ffe08a", "ffffff", 3.0], [-0.45, 0.6, 0.85, "7fe0c4", "ffffff", 0.0],
		[1.0, 1.2, 1.4, "ffffff", "ff8f7a", 5.0], [2.2, 0.55, 0.75, "9a8cff", "ffffff", 0.0]]

## Horní plocha hromady matrací.
var bed_height := 0.0

var _cloths: Array[ShaderMaterial] = []
var _sock: Array[Node3D] = []
var _piles: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _leaves: GPUParticles3D
var _glass := Shapes.material(Color("5fa3cf"))
var _random: RandomNumberGenerator
var _wind := 0.0
var _flow := 0.0
var _clock := 0.0


func _init(random: RandomNumberGenerator) -> void:
	_random = random
	_light()
	Look.add(self, "zabradli_strecha", Vector3(0, DECK, 0))
	Look.add(self, "zabradli_trubky")
	_furnish()
	_hang_laundry()
	_add_sock(Vector3(0.0, DECK, -1.35))
	for p in 2:
		_piles.append(_add_pile(2.7 * (-1.0 if p == 0 else 1.0)))
	_add_estate()
	_add_leaves()


func _light() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var blue := ProceduralSkyMaterial.new()
	blue.sky_top_color = Color("0f63d0")
	blue.sky_horizon_color = Color("8fd2ff")
	blue.sky_curve = 0.12
	blue.ground_horizon_color = Color("8fd2ff")
	blue.ground_bottom_color = Color("8fc79a")
	blue.sun_angle_max = 0.0
	sky.sky_material = blue
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfe4ff")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("8cc8f5")
	env.fog_density = 0.0034
	env.fog_sky_affect = 0.0
	Look._finish(env)
	env.glow_intensity = 0.3
	Look._add_environment(self, env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff3da")
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 42.0
	sun.look_at_from_position(Vector3(-0.55, 0.95, 0.75), Vector3.ZERO)
	add_child(sun)


func _furnish() -> void:
	Look.add(self, "strojovna", Vector3(3.95, DECK, -3.7), -0.12, 1.25)
	Look.add(self, "satelit", Vector3(-4.7, DECK, -4.3), 0.5, 1.2)
	Look.add(self, "holub", Vector3(3.4, DECK + 1.83, -3.2), -0.4, 1.2)
	Look.add(self, "kaktus", Vector3(-4.6, TERRACE, 1.0), 0.3, 0.8)
	Look.add(self, "trpaslik", Vector3(0.0, TERRACE, 0.75), 0.1, 0.85)


func _hang_laundry() -> void:
	var line := Shapes.cone(0.012, 0.012, 7.9)
	Shapes.add(self, line, Color("fff6e6"), Vector3(-1.35, DECK + 2.3, -2.9), Vector3(0, 0, PI / 2.0))
	for x: float in [-5.25, 2.65]:
		Shapes.add(self, Shapes.cone(0.05, 0.05, 2.4), Color("2f9c95"), Vector3(x, DECK + 1.2, -2.9))
		Shapes.add(self, Shapes.ball(0.09), Color("ffc53a"), Vector3(x, DECK + 2.42, -2.9))
	for spec: Array in CLOTHS:
		var plane := PlaneMesh.new()
		plane.size = Vector2(spec[1], spec[2])
		plane.orientation = PlaneMesh.FACE_Z
		plane.subdivide_width = 14
		plane.subdivide_depth = 14
		plane.center_offset = Vector3(0, -spec[2] / 2.0, 0)
		var m := ShaderMaterial.new()
		m.shader = load("res://minihry/zabradli/pradlo.gdshader")
		m.set_shader_parameter("tint", Color(spec[3] as String))
		m.set_shader_parameter("stripe", Color(spec[4] as String))
		m.set_shader_parameter("stripes", spec[5])
		m.set_shader_parameter("phase", _random.randf() * TAU)
		m.set_shader_parameter("weave", Look.texture("latka", "normal"))
		var cloth := MeshInstance3D.new()
		cloth.mesh = plane
		cloth.material_override = m
		cloth.position = Vector3(spec[0], DECK + 2.3, -2.9)
		cloth.extra_cull_margin = 1.0
		add_child(cloth)
		_cloths.append(m)
		for k: float in [-0.42, 0.42]:
			Shapes.add(self, Shapes.box(Vector3(0.045, 0.14, 0.05)), Color("ff9d3c"), cloth.position + Vector3(k * spec[1], 0.0, 0.0))


## Rukáv je řetěz pěti kroužků, každý visí na předchozím.
func _add_sock(at: Vector3) -> void:
	Look.add(self, "zabradli_stozar", at)
	var parent: Node3D = self
	for i in 5:
		var joint := Node3D.new()
		joint.position = at + Vector3(0, 3.2, 0) if i == 0 else Vector3(0.36, 0, 0)
		parent.add_child(joint)
		var wide := 0.24 - 0.026 * i
		Shapes.add(joint, Shapes.cone(wide, wide - 0.026, 0.37), Color("ff6a2b") if i % 2 == 0 else Color("fffaf0"), Vector3(0.18, 0, 0), Vector3(0, 0, -PI / 2.0))
		_sock.append(joint)
		parent = joint


func _add_pile(x: float) -> Node3D:
	var pile := Node3D.new()
	pile.position = Vector3(x, TERRACE, PILE_Z)
	add_child(pile)
	var covers := ["fff3dd", "bfe3ff", "ffd0d8", "d9f2c4", "ffe9a8"]
	var bands := ["3f7fd8", "f0605a", "3fae74", "e59a2e", "8a63d2"]
	var first := _random.randi() % 5
	for i in LAYERS:
		var m := Look.add(pile, "zabradli_matrace", Vector3(_random.randf_range(-0.12, 0.12), 0.27 * i, _random.randf_range(-0.1, 0.1)),
				_random.randf_range(-0.16, 0.16), 1.15)
		Look.tint(m, "latka_potah", Color(covers[(first + i) % 5] as String))
		Look.tint(m, "latka_pruh", Color(bands[(first + i * 2) % 5] as String))
	bed_height = TERRACE + 0.27 * (LAYERS - 1) + 0.34
	return pile


## Hromada se pod dopadem promáčkne a zase napruží.
func bounce(player: int) -> void:
	var t := create_tween()
	t.tween_property(_piles[player], "scale", Vector3(1.12, 0.62, 1.12), 0.08)
	t.tween_property(_piles[player], "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _add_estate() -> void:
	var lawn := Look.plate(self, "trava", Vector2(420, 260), 0.12, Color(1.15, 1.45, 0.75))
	lawn.position = Vector3(0, GROUND, -90)
	for spec: Array in [[-7.5, 5.0], [9.5, 5.0]]:
		var road := Look.plate(self, "asfalt", Vector2(spec[1], 200), 0.2, Color(1.5, 1.5, 1.6))
		road.position = Vector3(spec[0] * 2.2, GROUND + 0.05, -90)
	for spec: Array in [[-30, -44, 5.0, 0.3], [-52, -66, 5.4, 0.15], [-17, -86, 5.6, 0.0], [7, -98, 5.4, 0.1], [31, -84, 5.7, -0.1],
			[50, -60, 5.2, -0.3], [32, -40, 4.6, -0.35], [-42, -112, 5.8, 0.1], [62, -108, 5.8, -0.2], [-76, -96, 5.8, 0.2], [18, -128, 6.0, 0.0], [-6, -138, 6.2, 0.0]]:
		_switch_off(Look.shadowless(Look.add(self, "panelak", Vector3(spec[0], GROUND, spec[1]), spec[3], spec[2])))
	for i in 34:
		var side := -1.0 if i % 2 == 0 else 1.0
		Look.shadowless(Look.add(self, "strom", Vector3(side * _random.randf_range(9.0, 60.0), GROUND, _random.randf_range(-95.0, -6.0)),
				_random.randf() * TAU, _random.randf_range(2.2, 3.4)))
	for i in 6:
		var cloud := Look.shadowless(Look.add(self, "valhala_mrak", Vector3(-70 + 28.0 * i, 13.0 + 5.0 * (i % 3), -95 - 9.0 * (i % 2)),
				_random.randf() * TAU, 3.0 + (i % 3)))
		_clouds.append(cloud)


## Ve dne se v oknech nesvítí.
func _switch_off(house: Node3D) -> void:
	for m: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name == "okno_svit":
				m.set_surface_override_material(i, _glass)


func _add_leaves() -> void:
	_leaves = GPUParticles3D.new()
	_leaves.amount = 46
	_leaves.lifetime = 2.6
	_leaves.position = Vector3(0, 0.6, 0.6)
	_leaves.visibility_aabb = AABB(Vector3(-20, -8, -8), Vector3(40, 16, 16))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(9, 3, 2.2)
	move.gravity = Vector3.ZERO
	move.initial_velocity_max = 0.4
	move.spread = 180.0
	move.angle_max = 360.0
	move.angular_velocity_min = -260.0
	move.angular_velocity_max = 260.0
	move.scale_min = 0.6
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0))
	fade.add_point(Vector2(0.15, 1))
	fade.add_point(Vector2(0.8, 1))
	fade.add_point(Vector2(1, 0))
	move.scale_curve = CurveTexture.new()
	(move.scale_curve as CurveTexture).curve = fade
	_leaves.process_material = move
	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("ffb13d")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = m
	_leaves.draw_pass_1 = quad
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_leaves)


## wind −1 až 1 podle pravidel, force 0 až 1, jak moc už fouká.
func blow(wind: float, force: float, delta: float, at_once := false) -> void:
	var goal := wind * lerpf(0.45, 1.25, force)
	_wind = goal if at_once else Smooth.num(_wind, goal, 9.0, delta)
	_clock += delta
	_flow += delta * (1.6 + absf(_wind) * 6.0)
	for m in _cloths:
		m.set_shader_parameter("wind", _wind)
		m.set_shader_parameter("flow", _flow)
	_swing_sock()
	(_leaves.process_material as ParticleProcessMaterial).gravity = Vector3(_wind * 13.0, -0.5, 0)
	for c in _clouds:
		c.position.x = wrapf(c.position.x + delta * (1.0 + 2.5 * force), -95.0, 95.0)


func _swing_sock() -> void:
	var strong := minf(absf(_wind), 1.0)
	var way := 1.0 if _wind >= 0.0 else -1.0
	# Za bezvětří rukáv visí, při poryvu stojí vodorovně a třepe se.
	var droop := lerpf(1.45, 0.05, strong)
	_sock[0].rotation.z = -droop if way > 0.0 else PI + droop
	for i in range(1, 5):
		_sock[i].rotation.z = -way * 0.09 * (1.0 - strong) + sin(_flow * 2.6 - i * 1.1) * 0.13 * strong
