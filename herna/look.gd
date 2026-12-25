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
	"pole": ["omitka", 1.4, 0.5], "ploutev": ["srst", 1.4, 0.4],
}
## Skála a listí mají vlastní barvu nebo tmavé stíny, proto se barva modelu zesvětlí.
const BRIGHTEN := {"listi": 1.7, "jehlici": 1.8, "srst": 1.35, "vlasy": 1.05, "skala": 1.5, "kura": 1.4,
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
		m.emission_energy_multiplier = {"zar": 2.6, "okno": 1.7, "lampion": 2.2}.get(kind, 1.0)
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
