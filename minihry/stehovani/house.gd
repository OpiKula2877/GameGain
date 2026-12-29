class_name StehovaniHouse
extends Node3D
## Oprýskané schodiště v řezu, dveře sousedů a co si kdo odložil na chodbu. Souřadnice jsou ty z obrazovky,
## zrcadlení se týká jen zdí a výšky podlahy.

const CLUTTER := {"pracka": ["pracka", 0.6], "kytka": ["kaktus", 0.62], "boty": ["stehovani_botnik", 1.0], "kocarek": ["stehovani_kocarek", 1.0]}
const PEOPLE: Array[String] = ["stehovani_pani", "babka", "stehovani_pan"]
const SIZES: Array[float] = [0.95, 0.85, 0.95]

var mirror := 1.0

var _stairs: Node3D
var _sun: DirectionalLight3D
var _lamps: Array[OmniLight3D] = []
var _leaves: Array[Node3D] = []
var _people: Array[Node3D] = []
var _things: Array[Node3D] = []
var _age := 0.0
var _view := {}


func _init() -> void:
	_air()
	_stairs = Look.add(self, "stehovani_schody")
	for i in 2:
		var hinge := Node3D.new()
		add_child(hinge)
		Look.add(hinge, "stehovani_dvere")
		_leaves.append(hinge)
	for i in 3:
		_people.append(Look.add(self, PEOPLE[i], Vector3.ZERO, 0.0, SIZES[i]))


## Natočí dům na správnou stranu. Stačí jednou, s prvním pohledem.
func turn(side: float) -> void:
	mirror = side
	_stairs.scale.x = mirror
	_sun.look_at_from_position(Vector3(-0.45 * mirror, 1.0, 0.75), Vector3.ZERO)
	for l in _lamps:
		l.position.x = absf(l.position.x) * signf(l.get_meta("side")) * mirror
	for i in 2:
		var at := StehovaniPeople.DOORS[i]
		# Panty jsou na straně od diváka a křídlo se otvírá dovnitř bytu.
		_leaves[i].position = place(shown(at + Vector2(0.1 * signf(at.x), 0.515)))


func shown(at: Vector2) -> Vector2:
	return at * Vector2(mirror, 1.0)


## Místo na schodech pod bodem z obrazovky.
func place(at: Vector2) -> Vector3:
	return Vector3(at.x, StehovaniStairs.height(shown(at)), at.y)


func _air() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("5e4532")
	env.sky = Look.sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffdcb0")
	env.ambient_light_energy = 0.36
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Look._finish(env)
	Look._add_environment(self, env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe0ac")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	_sun = sun
	for spec: Array in [[Vector3(4.6, 6.2, -1.9), "ffb85a", 1.2, 4.0], [Vector3(-4.8, 5.2, -0.4), "ffc87a", 0.8, 4.0], [Vector3(4.6, 4.3, 1.4), "ffc87a", 0.7, 4.0], [Vector3(-5.0, 3.0, 2.6), "ffc87a", 0.7, 4.0]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.set_meta("side", spec[0].x)
		_lamps.append(l)
		l.light_color = Color(spec[1])
		l.light_energy = spec[2]
		l.omni_range = spec[3]
		add_child(l)


func show_people(view: Dictionary, at_once: bool) -> void:
	_view = view
	if _things.is_empty():
		for c: Dictionary in view.clutter:
			var spec: Array = CLUTTER[c.kind]
			# Čelem k divákovi, zezadu není poznat, co to je.
			_things.append(Look.add(self, spec[0], place(c.at), 0.0, spec[1]))
	if at_once:
		_move(1.0)


func _process(delta: float) -> void:
	_age += delta
	if not _view.is_empty():
		_move(1.0 - exp(-delta * 14.0))


func _move(k: float) -> void:
	for i in 2:
		var d: Dictionary = _view.doors[i]
		var side := signf(StehovaniPeople.DOORS[i].x) * mirror
		var gap: float = {"zavreno": 0.0, "cvak": 0.32, "venku": 1.5}[d.state]
		if d.state == "cvak":
			gap += 0.06 * sin(_age * 22.0)
		# Zavřené křídlo leží podél zdi směrem od diváka, čelem na chodbu.
		_leaves[i].rotation.y = lerpf(_leaves[i].rotation.y, PI / 2.0 - side * gap, k)
		_leaves[i].scale.z = side
		var who := _people[i]
		who.visible = d.state != "zavreno"
		who.position = place(d.at) if d.out > 0.4 else Vector3(d.at.x, place(d.at - Vector2(side * 0.7, 0)).y, d.at.y)
		who.rotation = Vector3(0, -side * PI / 2.0 + side * 0.7 * d.out, 0.05 * sin(_age * 3.0 + i))
	var man := _people[2]
	man.position = place(_view.walker.at) + Vector3(0, 0.04 * absf(sin(_age * 7.0)) * float(not _view.walker.stuck), 0)
	man.rotation.y = lerp_angle(man.rotation.y, 0.35 if _view.walker.stuck else _view.walker.way * 1.2, k)
	man.rotation.z = 0.07 * sin(_age * 7.0) * float(not _view.walker.stuck)
