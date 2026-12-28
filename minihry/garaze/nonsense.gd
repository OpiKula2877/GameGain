class_name GarageNonsense
extends Node3D
## Co čeká za vraty. Osm nesmyslů, každý se hýbe po svém, ale jen když jsou vrata otevřená.

const KINDS := ["krava", "trpaslici", "pracka", "raketa", "disko", "zachod", "kachny", "vecirek"]

var kind := ""
var awake := false:
	set(value):
		if awake != value:
			awake = value
			visible = value
			for p in _sparks:
				p.emitting = value

var _things: Array[Node3D] = []
var _guests: Array[Pawn] = []
var _lights: Array[Light3D] = []
var _sparks: Array[GPUParticles3D] = []
var _age := 0.0
var _hop := 0.0


## Střed garáže je v počátku, vrata míří k ose Z, hloubka je 3,4. guests jsou figurky, které zrovna nehrají.
static func create(name: String, guests: Array[String]) -> GarageNonsense:
	var n := GarageNonsense.new()
	n.kind = name
	n._build(guests)
	n.visible = false
	return n


func _build(guests: Array[String]) -> void:
	match kind:
		"krava":
			_thing("krava", Vector3(0, 0, -0.75), 0.0, 0.98)
		"trpaslici":
			for i in 5:
				_thing("trpaslik", Vector3((i % 3 - 1) * 0.72 + (0.36 if i > 2 else 0.0), 0, -0.6 - 0.75 * (i / 3)), 0.0, 1.0 + 0.25 * (i / 3))
		"pracka":
			_thing("pracka", Vector3(0, 0, -0.9), 0.15, 1.35)
			_smoke(Vector3(0, 0.2, -0.3), 0.3, 26, Color(1, 1, 1, 0.75))
		"raketa":
			_thing("raketa", Vector3(0, 0, -1.0), 0.0, 1.0)
			_smoke(Vector3(0, 0.05, -0.9), 0.5, 30, Color(0.95, 0.85, 0.75, 0.3))
			_light(Vector3(0, 0.2, -0.6), Color("ff8a2a"), 2.0)
		"disko":
			var ball := Shapes.add(self, Shapes.ball(0.32), Color("dfe6ff"), Vector3(0, 1.85, -0.9))
			(ball.material_override as StandardMaterial3D).metallic = 1.0
			(ball.material_override as StandardMaterial3D).roughness = 0.12
			_things.append(ball)
			_guest(guests[0], Vector3(-0.45, 0, -0.9), 1.15)
			_guest(guests[1], Vector3(0.5, 0, -1.2), 1.15)
			for color: Color in [Color("ff3fa4"), Color("3fd0ff"), Color("ffe04a")]:
				_light(Vector3(0, 1.6, -0.8), color, 1.3)
		"zachod":
			_thing("zachod_misa", Vector3(0, 0, -1.2), 0.0, 1.25)
			_guest(guests[2], Vector3(0, 0.62, -1.0), 1.05)
		"kachny":
			for i in 9:
				var row := 0 if i < 4 else (1 if i < 7 else 2)
				_thing("kachna", Vector3([-0.75, -0.25, 0.25, 0.75, -0.5, 0.0, 0.5, -0.25, 0.25][i] * 1.15, row * 0.44, -0.7 - row * 0.15), sin(i * 2.1) * 0.4, 0.62)
		"vecirek":
			_thing("gauc", Vector3(0, 0, -1.2), 0.0, 1.25)
			_guest(guests[3], Vector3(-0.38, 0.42, -1.1), 1.0)
			_thing("trpaslik", Vector3(0.42, 0.46, -1.1), -0.2, 0.9)
			_smoke(Vector3(0, 1.0, -1.0), 0.45, 18, Color(0.8, 0.95, 0.75, 0.5))
			_light(Vector3(0, 1.7, -0.5), Color("a0ff7a"), 1.6)


func _thing(name: String, pos: Vector3, turn: float, size: float) -> void:
	var t := Look.add(self, name, pos, turn, size)
	t.set_meta("at", pos)
	_things.append(t)


func _guest(id: String, pos: Vector3, size: float) -> void:
	var p := Pawn.new(id, 0)
	p.position = pos
	p.scale = Vector3.ONE * size
	p.ring.visible = false
	add_child(p)
	_guests.append(p)


func _light(pos: Vector3, color: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 3.2
	add_child(l)
	_lights.append(l)


func _smoke(pos: Vector3, size: float, amount: int, color: Color) -> void:
	var s := Look.smoke(size, amount, 1.8, color)
	s.position = pos
	s.preprocess = 0.6
	s.emitting = false
	add_child(s)
	_sparks.append(s)


func _process(delta: float) -> void:
	if not awake:
		return
	_age += delta
	match kind:
		"krava":
			_things[0].rotation.z = sin(_age * 2.2) * 0.05
			_things[0].position.z = -0.75 + smoothstep(0.0, 0.8, _age) * 0.35
		"trpaslici", "kachny":
			for i in _things.size():
				var beat := _age * 7.0 + i * 1.3
				_things[i].position.y = (_things[i].get_meta("at") as Vector3).y + maxf(0.0, sin(beat)) * 0.16
				_things[i].rotation.z = cos(beat) * 0.09
		"pracka":
			_things[0].position = Vector3(sin(_age * 41.0) * 0.05, absf(sin(_age * 23.0)) * 0.08, -0.9 + sin(_age * 3.0) * 0.15)
			_things[0].rotation = Vector3(0, 0.15 + sin(_age * 17.0) * 0.09, sin(_age * 29.0) * 0.06)
		"raketa":
			_things[0].position = Vector3(sin(_age * 47.0) * 0.025, 0.12 + sin(_age * 3.0) * 0.06, -1.0)
			_lights[0].light_energy = 1.8 + 0.8 * sin(_age * 31.0)
		"disko":
			_things[0].rotation.y = _age * 2.0
			for i in 3:
				var a := _age * 3.0 + i * TAU / 3.0
				_lights[i].position = Vector3(cos(a) * 0.8, 1.2 + 0.4 * sin(a * 1.7), -0.6 + sin(a) * 0.5)
		"zachod":
			_guests[0].rotation.z = sin(_age * 9.0) * 0.05
	_hop -= delta
	if _hop <= 0.0 and not _guests.is_empty():
		_hop = 0.45
		var g: Pawn = _guests.pick_random()
		g.reach("nahoru" if randf() < 0.6 else "stranou")
		if kind == "disko":
			g.hop()
