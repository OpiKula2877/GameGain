class_name Look
## Modely ze Sculty a jejich povrchy. Textura se vybírá podle začátku názvu materiálu.

## název: [textura, opakování na metr, síla reliéfu]
const SURFACES := {
	"srst": ["srst", 1.7, 1.0], "supiny": ["supiny", 1.5, 1.0], "latka": ["latka", 3.0, 0.7],
	"vlna": ["vlna", 4.0, 1.0], "kuze": ["kuze", 4.0, 0.5], "drevo": ["drevo", 1.15, 1.0],
	"papir": ["papir", 1.1, 0.35], "korek": ["omitka", 6.0, 1.0], "popel": ["skala", 2.5, 1.0],
	"zar": ["skala", 2.0, 1.0], "vlasy": ["srst", 1.3, 0.8], "kura": ["kura", 1.3, 1.2],
	"listi": ["listi", 0.6, 1.6], "jehlici": ["jehlici", 1.1, 1.2], "skala": ["skala", 0.7, 1.0],
	"beton": ["beton", 0.42, 0.8], "omitka": ["omitka", 1.5, 0.6], "tasky": ["tasky", 0.95, 1.0],
	"cihly": ["cihly", 1.6, 1.0], "hlina": ["omitka", 3.0, 1.0], "kov": ["kov", 1.5, 0.3],
	"trava": ["trava", 1.1, 1.0], "pole": ["omitka", 1.4, 0.5], "ploutev": ["srst", 1.4, 0.4],
}
## Skála a listí mají vlastní barvu nebo tmavé stíny, proto se barva modelu zesvětlí.
const BRIGHTEN := {"trava": 2.6, "listi": 1.7, "jehlici": 1.8, "srst": 1.35, "vlasy": 1.05, "skala": 1.5, "kura": 1.4,
		"popel": 1.5, "drevo": 1.3, "vlna": 1.2}

static var _materials := {}


static func model(name: String) -> Node3D:
	var scene: PackedScene = load("res://assets/modely/%s.glb" % name)
	var node: Node3D = scene.instantiate()
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, _dress(m.mesh.surface_get_material(i)))
	return node


## Přidá model do scény.
static func add(parent: Node3D, name: String, pos := Vector3.ZERO, turn := 0.0, size := 1.0) -> Node3D:
	var node := model(name)
	node.position = pos
	node.rotation.y = turn
	node.scale = Vector3.ONE * size
	node.set_meta("decor", name)
	parent.add_child(node)
	return node


## Věc bez stínu. Ploché, svítící a vzdálené věci ho nepotřebují a stíny stojí nejvíc času.
static func shadowless(node: Node3D) -> Node3D:
	for m: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func texture(name: String, map: String) -> Texture2D:
	return load("res://assets/textury/%s_%s.webp" % [name, map])


static func _dress(source: StandardMaterial3D) -> StandardMaterial3D:
	var key := "%s %s" % [source.resource_name, source.albedo_color]
	if not _materials.has(key):
		_materials[key] = surface(source.resource_name.get_slice("_", 0), source)
	return _materials[key]


## Povrch daného druhu. Barvu, lesk a svit bere z předlohy.
static func surface(kind: String, source: StandardMaterial3D) -> StandardMaterial3D:
	var m: StandardMaterial3D = source.duplicate()
	if m.emission_enabled:
		m.emission_energy_multiplier = {"zar": 2.6, "okno": 1.7, "lampion": 2.2, "neon": 3.2}.get(kind, 1.0)
	match kind:
		"plet":
			m.rim_enabled = true
			m.rim = 0.35
			m.rim_tint = 0.7
		"lak", "guma", "oko":
			m.clearcoat_enabled = true
			m.clearcoat_roughness = 0.12
		"sklo":
			m.rim_enabled = true
			m.rim = 0.8
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"srst", "vlna", "vlasy":
			m.rim_enabled = true
			m.rim = 0.45
			m.rim_tint = 0.8
		"list":
			m.backlight_enabled = true
			m.backlight = m.albedo_color * 0.7
	if not SURFACES.has(kind):
		return m
	var look: Array = SURFACES[kind]
	var bright: float = BRIGHTEN.get(kind, 1.1)
	m.albedo_color = Color(m.albedo_color.r * bright, m.albedo_color.g * bright, m.albedo_color.b * bright,
			m.albedo_color.a)
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * look[1]
	m.albedo_texture = texture(look[0], "barva")
	m.normal_enabled = true
	m.normal_texture = texture(look[0], "normal")
	m.normal_scale = look[2]
	m.ao_enabled = true
	m.ao_texture = texture(look[0], "orm")
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if m.metallic < 0.5:
		m.roughness = 1.0
	m.roughness_texture = texture(look[0], "orm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if kind == "kov":
		m.roughness = 1.0
	return m


## Obloha za soumraku. Dává i odlesky na kov a sklo v náhledech.
static func sky() -> Sky:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/obloha.gdshader")
	mat.set_shader_parameter("clouds", _cloud_noise())
	var s := Sky.new()
	s.sky_material = mat
	s.radiance_size = Sky.RADIANCE_SIZE_128
	return s


static func _cloud_noise() -> Texture2D:
	return texture("omitka", "barva")


## Soumrak venku: obloha, mlha, slunce a studené doplňkové světlo.
static func add_evening(parent: Node3D, fog := 0.0045) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9b4dc")
	env.ambient_light_energy = 0.6
	env.ambient_light_sky_contribution = 0.25
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("a78bb0")
	env.fog_density = fog
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.0
	_finish(env)
	_add_environment(parent, env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd9ae")
	sun.light_energy = 2.3
	sun.light_angular_distance = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 55.0
	sun.look_at_from_position(Vector3(-0.62, 0.62, -0.76), Vector3.ZERO)
	parent.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("a9b8ff")
	fill.light_energy = 0.4
	fill.light_specular = 0.0
	fill.look_at_from_position(Vector3(0.7, 0.5, 0.6), Vector3.ZERO)
	parent.add_child(fill)


## Noční obloha s měsícem, hvězdami a září města.
static func night_sky() -> Sky:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/noc.gdshader")
	mat.set_shader_parameter("clouds", _cloud_noise())
	var s := Sky.new()
	s.sky_material = mat
	s.radiance_size = Sky.RADIANCE_SIZE_128
	return s


## Noc ve městě: měsíc, záře nad obzorem a tolik okolního světla, aby bylo všechno vidět.
static func add_night(parent: Node3D, fog := 0.006) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = night_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8593dc")
	env.ambient_light_energy = 0.62
	env.ambient_light_sky_contribution = 0.1
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("4a3a70")
	env.fog_density = fog
	env.fog_sky_affect = 0.0
	_finish(env)
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	_add_environment(parent, env)
	# Měsíc svítí divákovi přes rameno, aby fasády a obličeje nezůstaly ve stínu.
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("b4c4ff")
	moon.light_energy = 1.15
	moon.light_angular_distance = 0.8
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	moon.directional_shadow_max_distance = 55.0
	moon.look_at_from_position(Vector3(-0.55, 0.8, 0.5), Vector3.ZERO)
	parent.add_child(moon)
	# Růžový odlesk města z druhé strany kreslí obrysy.
	var city := DirectionalLight3D.new()
	city.light_color = Color("ff8fb0")
	city.light_energy = 0.35
	city.light_specular = 0.3
	city.look_at_from_position(Vector3(0.8, 0.35, -0.6), Vector3.ZERO)
	parent.add_child(city)


## Uvnitř: tmavé pozadí, slabé okolní světlo. Lampy si přidá scéna.
static func add_indoor(parent: Node3D, ambient: Color, energy := 0.4) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0c0818")
	env.sky = sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_finish(env)
	_add_environment(parent, env)


static func _finish(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.12


static func _add_environment(parent: Node3D, env: Environment) -> void:
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)


## Povrch s texturou, která se opakuje podle souřadnic světa.
static func world_surface(texture_name: String, repeat: float, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * repeat
	m.albedo_texture = texture(texture_name, "barva")
	m.normal_enabled = true
	m.normal_texture = texture(texture_name, "normal")
	m.ao_enabled = true
	m.ao_texture = texture(texture_name, "orm")
	m.roughness_texture = texture(texture_name, "orm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_specular = 0.35
	return m


## Rovná plocha s texturou.
static func plate(parent: Node3D, texture_name: String, size: Vector2, repeat: float, tint := Color.WHITE) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = world_surface(texture_name, repeat, tint)
	parent.add_child(node)
	return node


## Barva nátěru „pole“, tedy tabulí a tlačítek, které mění barvu za hry.
static func paint(node: Node3D, color: Color, glow := 0.0) -> void:
	var key := "nater %s %s" % [color, glow]
	if not _materials.has(key):
		var source := StandardMaterial3D.new()
		source.albedo_color = color
		var m := surface("pole", source)
		m.roughness = 0.7
		m.metallic_specular = 0.25
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_materials[key] = m
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(i).resource_name == "pole":
				mesh.set_surface_override_material(i, _materials[key])


## Přebarví v modelu povrch daného jména, například lak auta. glow > 0 ho rozsvítí.
static func tint(node: Node3D, surface_name: String, color: Color, glow := 0.0) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.mesh.surface_get_material(i)
			if source.resource_name != surface_name:
				continue
			var key := "%s %s %s" % [surface_name, color, glow]
			if not _materials.has(key):
				var own: StandardMaterial3D = source.duplicate()
				own.albedo_color = color
				var m := surface(surface_name.get_slice("_", 0), own)
				if glow > 0.0:
					m.emission_enabled = true
					m.emission = color
					m.emission_energy_multiplier = glow
				_materials[key] = m
			mesh.set_surface_override_material(i, _materials[key])


## Jednorázový výtrysk kapek, jisker nebo konfet. Sám po sobě uklidí.
static func burst(parent: Node3D, pos: Vector3, colors: Array[Color], amount: int, speed: float,
		size := 0.09, glow := false, life := 1.3) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 75.0
	move.initial_velocity_min = speed * 0.4
	move.initial_velocity_max = speed
	move.gravity = Vector3(0, -5.5, 0)
	move.scale_min = 0.5
	move.scale_max = 1.4
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pick.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return i / float(colors.size())))
	pick.colors = PackedColorArray(colors)
	move.color_initial_ramp = GradientTexture1D.new()
	(move.color_initial_ramp as GradientTexture1D).gradient = pick
	p.process_material = move
	p.draw_pass_1 = _dot(size * 1.6, true) if glow else _chip(size)
	p.position = pos
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true


static func _chip(size: float) -> SphereMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.5
	var ball := SphereMesh.new()
	ball.radius = size / 2.0
	ball.height = size * 0.8
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = m
	return ball


## Prostředí pro malé náhledy figurek a kostek s průhledným pozadím.
static func studio() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.sky = sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9bfe2")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	return env


## Stoupající kouř.
static func smoke(size: float, amount: int, life: float, color := Color(0.85, 0.8, 0.88, 0.34)) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 12.0
	move.initial_velocity_min = size * 0.9
	move.initial_velocity_max = size * 1.5
	move.gravity = Vector3(0.05, 0.06, 0.02)
	move.angle_min = 0.0
	move.angle_max = 360.0
	move.scale_min = 0.7
	move.scale_max = 1.2
	move.turbulence_enabled = true
	move.turbulence_noise_strength = size * 0.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1))
	move.scale_curve = CurveTexture.new()
	(move.scale_curve as CurveTexture).curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(color, 0), color, Color(color, 0)])
	move.color_ramp = GradientTexture1D.new()
	(move.color_ramp as GradientTexture1D).gradient = fade
	p.process_material = move
	p.draw_pass_1 = _dot(size, false)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func fireflies(count: int, area: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = 7.0
	p.preprocess = 7.0
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = area
	move.gravity = Vector3.ZERO
	move.initial_velocity_min = 0.1
	move.initial_velocity_max = 0.35
	move.spread = 180.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.4
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.7, 1.0])
	var on := Color(2.6, 2.1, 0.7)
	fade.colors = PackedColorArray([Color(on, 0), Color(on, 1), Color(on, 0.15), Color(on, 1), Color(on, 0)])
	move.color_ramp = GradientTexture1D.new()
	(move.color_ramp as GradientTexture1D).gradient = fade
	p.process_material = move
	p.draw_pass_1 = _dot(0.09, true)
	p.visibility_aabb = AABB(-area * 1.2, area * 2.4)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _dot(size: float, glow: bool) -> QuadMesh:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = t
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	return q
