class_name CestaGround
extends Node3D
## Rozkopaný dvůr v lijáku: vlevo hospoda, vpravo vchod číslo 13, mezi nimi bahno. Při kreslení je tma
## a dvůr prázdný. Zastávky a překážky se objeví až s bleskem.

const PUB := Vector3(-8.35, 0, -1.0)
const HOUSE := Vector3(8.5, 0, -1.0)
const MODELS := {"hodiny": "sraz_hodiny", "pomnik": "sraz_pomnik"}
const SIZES := {"lavicka": 1.2, "houpacka": 1.0, "piskoviste": 0.95, "klepadlo": 1.0, "kontejner": 1.1, "stanek": 0.95, "vecerka": 0.52,
		"trafacka": 0.78, "zastavka": 0.56, "prolezacka": 0.88, "budka": 0.9, "automat": 1.05, "michacka": 1.2, "chata": 1.0,
		"hodiny": 0.85, "pomnik": 0.8}

## Zastávky, které právě stojí, podle obrázku.
var stops := {}

var _yard: Node3D
var _rings := {}
var _marks := {}
var _flash: DirectionalLight3D
var _lamps: Array[OmniLight3D] = []
var _beacons: Array[OmniLight3D] = []
var _age := 0.0
var _day := 0.0


func _init() -> void:
	_night()
	_mud()
	_houses()
	_clutter()
	add_child(_rain())
	_yard = Node3D.new()
	add_child(_yard)


## Místo plánku ve scéně: hospoda je vlevo, vchod vpravo.
static func at(place: Vector2, height := 0.0) -> Vector3:
	return Vector3(-place.y, height, place.x)


func _night() -> void:
	Look.add_night(self, 0.006)
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color("d8e4ff")
	_flash.light_energy = 0.0
	_flash.look_at_from_position(Vector3(0.3, 1.0, 0.5), Vector3.ZERO)
	add_child(_flash)
	for spec: Array in [[Vector3(-3.6, 4.6, 2.2), 1.0], [Vector3(3.6, 4.6, 2.2), 1.0], [Vector3(0, 4.8, -2.4), 1.0]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = Color("ffd09a")
		l.light_energy = 0.0
		l.omni_range = 9.5
		add_child(l)
		_lamps.append(l)


func _mud() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://herna/shadery/mokro.gdshader")
	for pair: Array in [["color_map", "barva"], ["normal_map", "normal"], ["orm_map", "orm"]]:
		paint.set_shader_parameter(pair[0], Look.texture("blato", pair[1]))
	paint.set_shader_parameter("large", Look.texture("omitka", "barva"))
	paint.set_shader_parameter("tint", Color(0.80, 0.86, 0.80))
	paint.set_shader_parameter("repeat", 0.3)
	paint.set_shader_parameter("wet", 0.16)
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 60)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = paint
	add_child(node)


func _houses() -> void:
	Look.add(self, "bar", PUB, 0.85, 1.15)
	Look.add(self, "neon_pivo", PUB + Vector3(-0.35, 3.1, 0.75), 0.6, 1.25)
	Look.add(self, "cesta_vchod", HOUSE, -0.85, 1.0)
	for spec: Array in [[PUB + Vector3(1.7, 1.7, 1.7), "ff9a48", 3.4, 6.0], [HOUSE + Vector3(-1.6, 1.8, 1.6), "ffd68a", 3.2, 5.5]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = Color(spec[1])
		l.light_energy = spec[2]
		l.omni_range = spec[3]
		add_child(l)
	for spec: Array in [["panelak", -13.0, -15.0, 0.3, 2.9], ["panelak_velky", 0.5, -19.0, 0.0, 1.1], ["panelak", 14.0, -15.0, -0.3, 2.9]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[3], spec[4])


func _clutter() -> void:
	for i in 5:
		var x := -4.6 + i * 2.3
		Look.add(self, "zabrana", Vector3(x, 0, -5.35), 0.06 * (i % 3 - 1), 1.35)
		var l := OmniLight3D.new()
		l.position = Vector3(x - 0.5, 1.25, -5.1)
		l.light_color = Color("ff8a24")
		l.omni_range = 2.8
		add_child(l)
		_beacons.append(l)
	for spec: Array in [["cesta_hromada", -6.6, -5.9, 0.4, 1.25], ["pytle", 6.4, -5.6, 0.2, 1.1], ["paleta", -5.2, 5.75, 0.3, 1.1],
			["sud", 5.7, 5.7, 0.0, 1.0], ["petardy_trubka", 3.9, 5.95, 0.1, 1.0], ["lampa", -3.0, -6.0, 0.0, 1.6], ["lampa", 3.0, -6.0, 0.0, 1.6],
			["ker", -9.8, 4.6, 0.0, 1.3], ["ker", 9.8, 4.6, 1.0, 1.3], ["strom", -11.6, -6.4, 0.0, 1.8], ["strom", 11.8, -6.2, 1.4, 1.9]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[3], spec[4])


func _rain() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 900
	p.lifetime = 0.75
	p.preprocess = 1.0
	# Jen před kamerou ne, tam by z kapek byly tlusté čáry.
	p.position = Vector3(0, 9.5, -1.5)
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(12, 0.5, 5.5)
	move.direction = Vector3(-0.12, -1, 0)
	move.spread = 1.0
	move.initial_velocity_min = 13.0
	move.initial_velocity_max = 15.0
	move.gravity = Vector3.ZERO
	p.process_material = move
	var drop := Shapes.box(Vector3(0.014, 0.5, 0.014))
	var paint := Shapes.material(Color(0.75, 0.84, 1.0, 0.30))
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = paint
	p.draw_pass_1 = drop
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-13, -11, -9), Vector3(26, 13, 18))
	return p


# --- Dvůr kola ---

func set_yard(new_stops: Array, blocks: Array) -> void:
	for c in _yard.get_children():
		c.queue_free()
	stops.clear()
	_rings.clear()
	_marks.clear()
	for s: Dictionary in new_stops:
		var pos := at(s.at)
		stops[s.id] = Look.add(_yard, MODELS.get(s.id, s.id), pos, -pos.x * 0.04, SIZES[s.id])
		var torus := TorusMesh.new()
		torus.inner_radius = 0.98
		torus.outer_radius = 1.1
		var ring := Shapes.add(_yard, torus, CestaMap.HALVES[int(CestaYard.far(s.at))], pos + Vector3(0, 0.03, 0), Vector3.ZERO, 0.3)
		ring.scale.y = 0.3
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings[s.id] = ring
	for b: Dictionary in blocks:
		var pos := at(b.at)
		Look.add(_yard, "cesta_" + b.id, pos, 0.5 if b.id == "bagr" else 0.0)
		if b.id == "kaluz":
			Look.add(_yard, "kachna", pos + Vector3(0.1, 0.0, 0.1), 0.7, 0.62)


## Kruh pod zastávkou v barvě toho, kdo se u ní stavil.
func mark_stop(id: String, color: Color) -> void:
	if _marks.get(id) != color:
		_marks[id] = color
		_rings[id].material_override = Shapes.material(color, 1.0)


func marks() -> Dictionary:
	return _marks


## day: 0 zhasnutý dvůr, 1 rozsvícený. flash: síla blesku.
func set_light(day: float, flash: float) -> void:
	_day = day
	_flash.light_energy = flash * 2.6
	for l in _lamps:
		l.light_energy = 2.3 * day


func day() -> float:
	return _day


func _process(delta: float) -> void:
	_age += delta
	for i in _beacons.size():
		_beacons[i].light_energy = 2.4 if fmod(_age + i * 0.23, 1.15) < 0.55 else 0.15
