class_name Lido
extends Node3D
## Sídlištní koupaliště v letním poledni: bazén, dlažba, kabinky, slunečníky a tobogán.

const WATER := -0.22
## Bazén na desce x, z.
const POOL := Rect2(-11.0, -6.6, 22.0, 7.2)

var _sun: DirectionalLight3D


func _init() -> void:
	_environment()
	_ground()
	_water()
	_furniture()


func _environment() -> void:
	var colors := ProceduralSkyMaterial.new()
	colors.sky_top_color = Color("1f7fd6")
	colors.sky_horizon_color = Color("bfe6f5")
	colors.ground_horizon_color = Color("bfe6f5")
	colors.ground_bottom_color = Color("7fb7c8")
	colors.sun_angle_max = 8.0
	var sky := Sky.new()
	sky.sky_material = colors
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bcdcf4")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Look._finish(env)
	env.glow_intensity = 0.3
	Look._add_environment(self, env)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color("fff0cf")
	_sun.light_energy = 1.9
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.2
	_sun.directional_shadow_max_distance = 45.0
	_sun.look_at_from_position(Vector3(-0.5, 0.9, 0.62), Vector3.ZERO)
	add_child(_sun)


func _ground() -> void:
	var tiles := Look.world_surface("dlazba", 0.42, Color(1.0, 0.93, 0.84))
	var far := 40.0
	for r: Rect2 in [Rect2(-far, POOL.end.y, far * 2.0, 16.0), Rect2(-far, POOL.position.y - 4.6, far * 2.0, 4.6),
			Rect2(-far, POOL.position.y, far + POOL.position.x, POOL.size.y), Rect2(POOL.end.x, POOL.position.y, far - POOL.end.x, POOL.size.y)]:
		_slab(r, 0.0, tiles)
	# Trávník za kabinkami a bílý lem kolem vody.
	_slab(Rect2(-60, -60, 120, 60.0 + POOL.position.y - 4.6), 0.0, Look.world_surface("trava", 0.3, Color(1.05, 1.15, 0.75)))
	var rim := Look.world_surface("omitka", 0.8, Color(1.0, 0.98, 0.94))
	for r: Rect2 in [Rect2(POOL.position.x, POOL.end.y - 0.12, POOL.size.x, 0.42), Rect2(POOL.position.x, POOL.position.y - 0.3, POOL.size.x, 0.42)]:
		_slab(r, 0.07, rim)
	_slab(Rect2(POOL.position.x, POOL.position.y - 0.1, POOL.size.x, 0.1), 0.0, rim)


## Kvádr s vrškem ve výšce top, dolů sahá pod hladinu.
func _slab(area: Rect2, top: float, surface: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(Vector3(area.size.x, 1.0, area.size.y))
	node.material_override = surface
	node.position = Vector3(area.get_center().x, top - 0.5, area.get_center().y)
	add_child(node)


func _water() -> void:
	var plane := PlaneMesh.new()
	plane.size = POOL.size
	var mat := ShaderMaterial.new()
	mat.shader = load("res://minihry/plamenak/voda.gdshader")
	mat.set_shader_parameter("waves", Look.texture("omitka", "normal"))
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = mat
	node.position = Vector3(POOL.get_center().x, WATER, POOL.get_center().y)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _furniture() -> void:
	Look.add(self, "plamenak_kabinky", Vector3(4.6, 0, -9.2), -0.08, 1.05)
	Look.add(self, "plamenak_tobogan", Vector3(-7.6, 0, -8.6), 0.4, 1.1)
	for spec: Array in [[-3.4, -8.2, Color("e8443c")], [0.6, -8.7, Color("2f8fd8")], [9.6, -7.9, Color("f2a21c")]]:
		Look.paint(Look.add(self, "plamenak_slunecnik", Vector3(spec[0], 0, spec[1]), 0.3, 1.1), spec[2])
	for spec: Array in [[-4.3, -7.6, 0.25], [-0.4, -7.9, -0.2]]:
		Look.add(self, "plamenak_lehatko", Vector3(spec[0], 0, spec[1]), spec[2], 1.05)
	for spec: Array in [["strom", -13.0, -13.0, 3.2], ["strom", -3.0, -15.0, 3.4], ["strom", 1.6, -14.0, 2.9], ["strom", 10.6, -13.5, 3.5],
			["ker", -11.0, -10.6, 1.6], ["ker", 8.4, -10.4, 1.3]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[1], spec[3])
	for i in 14:
		Look.shadowless(Look.add(self, "ker", Vector3(-26.0 + i * 4.0, 0, -19.0 - i % 3), i, 3.0 + 0.4 * (i % 2)))
	for spec: Array in [[-6.5, -30.0, 0.15, 3.4], [8.5, -32.0, -0.12, 3.6]]:
		var block := Look.shadowless(Look.add(self, "panelak", Vector3(spec[0], 0, spec[1]), spec[2], spec[3]))
		# V poledne se nesvítí.
		Look.tint(block, "okno_svit", Color("4f7d92"), 0.3)
