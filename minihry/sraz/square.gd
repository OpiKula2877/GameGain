class_name SrazSquare
extends Node3D
## Kulaté náměstí s kašnou, zrána a v mlze. Místa stojí dokola a natáčejí se tak, aby ta vybraná
## byla vpředu, takže figurky nikdy nečekají pod nápisem ani za kašnou.

const RING := 5.6
const COUNT := 8
## Kde u místa stojí ten, kdo čeká: před ním, směrem ke kameře.
const FRONT := 1.95
## Mlha podle vzdálenosti od kamery: kde začíná a kde už není vidět nic. Figurky vpředu jsou ostré vždycky.
const THICK := Vector2(7.5, 21.0)
const THIN := Vector2(15.0, 92.0)
const MODELS := {"hodiny": "sraz_hodiny", "pomnik": "sraz_pomnik"}
const SIZES := {"lavicka": 1.6, "houpacka": 1.3, "piskoviste": 1.25, "klepadlo": 1.3, "kontejner": 1.45, "stanek": 1.25, "vecerka": 0.72,
		"garaz": 1.05, "trafacka": 1.0, "zastavka": 0.78, "prolezacka": 1.15, "budka": 1.15, "automat": 1.35, "michacka": 1.6, "chata": 1.3,
		"bar": 0.72, "hodiny": 1.05, "pomnik": 1.0}
const HEARTS: Array[Vector3] = [Vector3(-0.85, 2.75, 0.1), Vector3(0.0, 3.15, 0.0), Vector3(0.85, 2.75, 0.1)]

## Místa, která právě stojí, podle obrázku.
var places := {}

var _env: Environment
var _plaza: Node3D
var _hearts: Array[Node3D] = []
var _lit := 0
var _age := 0.0


func _init() -> void:
	_morning()
	_ground()
	_fountain()
	_houses()


# --- Mlha ---

func set_fog(reach: Vector2) -> void:
	_env.fog_depth_begin = reach.x
	_env.fog_depth_end = reach.y


func fog() -> Vector2:
	return Vector2(_env.fog_depth_begin, _env.fog_depth_end)


func _morning() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = Look.sky()
	var paint: ShaderMaterial = _env.sky.sky_material
	for spec: Array in [["top", "7fb0e0"], ["middle", "e9a6c0"], ["low", "ffc89c"], ["glow", "ffe2a8"], ["ground", "d99fb2"]]:
		paint.set_shader_parameter(spec[0], Color(spec[1]))
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("d8c4e4")
	_env.ambient_light_energy = 0.55
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.fog_enabled = true
	_env.fog_light_color = Color("d99fb2")
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_density = 0.96
	_env.fog_depth_curve = 0.8
	_env.fog_sky_affect = 0.5
	set_fog(THICK)
	Look._finish(_env)
	_env.glow_intensity = 0.4
	var holder := WorldEnvironment.new()
	holder.environment = _env
	add_child(holder)
	# Slunce teprve vylézá za domy, zepředu svítí obloha.
	for spec: Array in [[Vector3(-0.75, 0.42, -0.35), "ffc890", 2.0, true], [Vector3(0.35, 0.75, 0.8), "ffe6dc", 0.75, false]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = Color(spec[1])
		sun.light_energy = spec[2]
		sun.shadow_enabled = spec[3]
		sun.shadow_blur = 1.6
		sun.directional_shadow_max_distance = 40.0
		sun.look_at_from_position(spec[0], Vector3.ZERO)
		add_child(sun)


# --- Náměstí ---

func _ground() -> void:
	Look.plate(self, "trava", Vector2(90, 80), 0.42, Color(0.72, 0.86, 0.62))
	_plaza = Node3D.new()
	add_child(_plaza)
	var stone := Look.world_surface("dlazba", 0.34, Color(1.0, 0.83, 0.74))
	var edge := Look.world_surface("beton", 0.5, Color(0.78, 0.66, 0.74))
	_sector(0.0, 9.3, 0.0, TAU, 0.012, edge)
	_sector(0.0, 9.0, 0.0, TAU, 0.022, stone)
	var lawn := Look.world_surface("trava", 0.6, Color(0.86, 1.05, 0.66))
	for i in COUNT:
		# Trávník mezi cestami. Cesty vedou k místům, proto se točí s nimi.
		var middle := (i + 0.5) * TAU / COUNT
		_sector(2.65, 4.05, middle - 0.27, middle + 0.27, 0.034, edge)
		_sector(2.75, 3.95, middle - 0.235, middle + 0.235, 0.044, lawn)
	for i in 4:
		var way := Vector3.BACK.rotated(Vector3.UP, (i + 0.5) * TAU / 4)
		var post := Look.add(self, "lampa", way * 3.35, (i + 0.5) * TAU / 4, 1.25)
		var light := OmniLight3D.new()
		light.position = Vector3(0, 1.9, 0.6)
		light.light_color = Color("ffd08a")
		light.light_energy = 1.6
		light.omni_range = 4.5
		post.add_child(light)


func _sector(inner: float, outer: float, from: float, to: float, height: float, paint: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(4, ceili((to - from) * 14.0))
	for i in steps:
		var a := Vector2.from_angle(lerpf(from, to, i / float(steps)))
		var b := Vector2.from_angle(lerpf(from, to, (i + 1) / float(steps)))
		for v: Vector2 in [a * inner, b * outer, a * outer, a * inner, b * inner, b * outer]:
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1, 0, 0, 1))
			# Úhel se měří od kamery doprava, stejně jako u míst.
			tool.add_vertex(Vector3(v.y, height, v.x))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = paint
	_plaza.add_child(node)


func _fountain() -> void:
	Look.add(self, "sraz_kasna")
	Look.add(self, "trpaslik", Vector3(0, 1.16, 0), 0.0, 1.0)
	add_child(_stream())
	for i in HEARTS.size():
		var heart := Look.add(self, "sraz_srdce", HEARTS[i], 0.0, 0.9)
		var foot := Vector3(HEARTS[i].x * 0.35, 1.2, 0)
		var string := Shapes.add(self, Shapes.cone(0.012, 0.012, foot.distance_to(HEARTS[i])), Color("f6e8d8"), (foot + HEARTS[i]) / 2.0,
				Vector3(0, 0, -atan2(HEARTS[i].x - foot.x, HEARTS[i].y - foot.y)))
		string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hearts.append(heart)
	light_hearts(0)


## Trpaslík v kašně dělá to, co trpaslíci v kašnách dělají.
func _stream() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 0.62
	p.preprocess = 1.0
	p.position = Vector3(0, 1.5, 0.34)
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3(0, 0.75, 1.0)
	move.spread = 1.5
	move.initial_velocity_min = 1.9
	move.initial_velocity_max = 2.05
	move.gravity = Vector3(0, -8.5, 0)
	p.process_material = move
	var drop := Shapes.ball(0.045)
	drop.radial_segments = 8
	drop.rings = 4
	drop.material = Shapes.material(Color("bdeeff"), 0.5)
	p.draw_pass_1 = drop
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _houses() -> void:
	for spec: Array in [["panelak_velky", 0.0, -21.0, 0.0, 1.25], ["panelak", -19.0, -13.0, 0.7, 3.0], ["panelak", 19.0, -13.0, -0.7, 3.0],
			["panelak", -23.0, -3.0, 1.1, 3.2], ["panelak", 23.0, -3.0, -1.1, 3.2],
			["strom", -10.6, -6.4, 0.0, 1.9], ["strom", 10.8, -5.8, 1.0, 2.1], ["strom", -12.2, 0.6, 2.0, 1.8], ["strom", 12.4, 1.0, 0.6, 1.9],
			["strom", -5.6, -10.6, 0.4, 1.7], ["strom", 5.4, -10.8, 2.4, 1.8], ["ker", -10.4, 4.0, 0.0, 1.5], ["ker", 10.4, 4.2, 1.0, 1.5],
			["ker", -8.4, -6.6, 1.0, 1.4], ["ker", 8.2, -7.0, 0.3, 1.4], ["ker", 0.0, -10.4, 0.3, 1.5]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[3], spec[4])


# --- Místa ---

## Úhel místa od kamery doprava, když je dopředu natočené místo číslo front.
static func angle(index: int, front: float) -> float:
	return wrapf((index - front) * TAU / COUNT, -PI, PI)


static func at(index: int, front: float, radius := RING) -> Vector3:
	var a := angle(index, front)
	return Vector3(sin(a), 0, cos(a)) * radius


## Které číslo má být vpředu: střed kratšího oblouku mezi oběma volbami, aby obě byly v přední půlce.
static func front_of(a: int, b: int) -> float:
	if a < 0 or b < 0:
		return maxi(maxi(a, b), 0)
	var apart := posmod(b - a, COUNT)
	return a + (apart if apart <= COUNT / 2 else apart - COUNT) / 2.0


## Postaví místa dokola. Prázdný seznam náměstí uklidí.
func set_places(ids: Array, front := 0.0) -> void:
	for node: Node3D in places.values():
		node.queue_free()
	places.clear()
	_plaza.rotation.y = -front * TAU / COUNT
	for i in ids.size():
		var pos := at(i, front)
		places[ids[i]] = Look.add(self, MODELS.get(ids[i], ids[i]), pos, pos.x * 0.05, SIZES[ids[i]])


## Bod nad místem, kam se zapíchne špendlík.
func top(id: String) -> Vector3:
	var node: Node3D = places[id]
	var high := 0.0
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		high = maxf(high, (m.transform * m.get_aabb()).end.y)
	return node.position + Vector3(0, high * node.scale.y, 0)


# --- Balonky ---

## Vybojované body jsou růžové balonky nad kašnou.
func light_hearts(points: int) -> void:
	for i in _hearts.size():
		Look.paint(_hearts[i], Color("ff3f74") if i < points else Color("8d86a0"), 0.55 if i < points else 0.0)
		if i >= _lit and i < points:
			_hearts[i].scale = Vector3.ONE * 1.7
	_lit = mini(points, _hearts.size())


func heart_place(index: int) -> Vector3:
	return HEARTS[index] + Vector3(0, 0.5, 0)


func _process(delta: float) -> void:
	_age += delta
	for i in _hearts.size():
		_hearts[i].rotation = Vector3(0, sin(_age * 0.9 + i) * 0.3, sin(_age * 1.3 + i * 2.0) * 0.09)
		var size := 1.15 if i < _lit else 0.8
		_hearts[i].scale = _hearts[i].scale.lerp(Vector3.ONE * size, 1.0 - exp(-delta * 5.0))
