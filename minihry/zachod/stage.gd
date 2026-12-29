class_name ZachodStage
extends Node3D
## Kousek bytu, který je zrovna vidět: podlahy, zdi, nábytek a hračky z pohledu PC.
## Celý byt neexistuje, dokud ho pravidla po konci neukážou.

const WALL := 0.85
const FLOORS := {"pokojik": ["vlna", 0.8, Color(0.60, 0.72, 1.0)], "zachod": ["dlazba", 0.8, Color(0.72, 0.94, 0.92)], "kuchyn": ["dlazba", 0.55, Color(1.0, 0.86, 0.62)],
		"obyvak": ["drevo", 0.42, Color(0.92, 0.64, 0.42)], "koupelna": ["dlazba", 0.8, Color(0.62, 0.80, 1.0)], "satna": ["vlna", 0.8, Color(0.95, 0.62, 0.70)],
		"jidelna": ["drevo", 0.42, Color(1.0, 0.76, 0.50)], "pradelna": ["dlazba", 0.55, Color(0.92, 0.90, 1.0)], "loznice": ["vlna", 0.8, Color(0.80, 0.64, 0.92)]}
## Model, zvětšení a posun vůči středu půdorysu.
const MODELS := {"zachod": ["zachod_misa", 1.0, Vector3(-0.11, 0, 0.12)], "postel": ["kocour_postel", 1.0, Vector3.ZERO], "komoda": ["kocour_komoda", 1.0, Vector3.ZERO],
		"linka": ["kocour_linka", 1.0, Vector3.ZERO], "stul": ["kocour_stul", 1.0, Vector3.ZERO], "vana": ["kocour_vana", 1.0, Vector3.ZERO],
		"pracka": ["pracka", 0.95, Vector3(0, 0, -0.05)], "gauc": ["gauc", 1.28, Vector3.ZERO], "stolek": ["kocour_stolek", 1.0, Vector3.ZERO],
		"skrin": ["kocour_skrin", 0.98, Vector3(0, 0, -0.05)], "kaktus": ["kaktus", 0.85, Vector3(-0.03, 0.12, 0)], "susak": ["zachod_susak", 1.0, Vector3.ZERO],
		"kachna": ["kachna", 0.42, Vector3.ZERO], "auticko": ["zachod_auticko", 1.0, Vector3.ZERO], "kostky": ["zachod_kostky", 0.9, Vector3.ZERO],
		"backory": ["zachod_backory", 1.0, Vector3.ZERO]}

var _floors: Array[MeshInstance3D] = []
var _walls: Array[MeshInstance3D] = []
var _caps: Array[MeshInstance3D] = []
var _surfaces := {}
var _things := {}
var _plaster := Look.world_surface("papir", 0.5, Color(0.98, 0.84, 0.66))
var _wood := Look.world_surface("drevo", 0.5, Color(0.72, 0.42, 0.28))
var _box := Shapes.box(Vector3.ONE)
var _plane := PlaneMesh.new()


func _init() -> void:
	_plane.size = Vector2.ONE


## Promítne pohled. Po konci je v něm celý plán.
func show_view(view: Dictionary) -> void:
	var all: Variant = view.plan
	_lay_floors(view.floors if all == null else all.rooms)
	_raise_walls(view.walls if all == null else all.walls)
	var here := {}
	for i: Dictionary in (view.items if all == null else all.items):
		here["%s %s" % [i.kind, i.rect.position]] = [i.kind, (i.rect as Rect2).get_center(), i.turn]
	for toy: Dictionary in view.toys:
		here["hračka %d" % toy.id] = [toy.kind, toy.pos, toy.id * 1.9]
	for key: String in _things.keys():
		if not here.has(key):
			_things[key].queue_free()
			_things.erase(key)
	for key: String in here:
		if not _things.has(key):
			_things[key] = _thing(here[key][0], here[key][1], here[key][2])


## Uzel hračky, kterou zrovna někdo odkopl. Scéna ji nechá odletět.
func take_toy(kind: String, at: Vector2) -> Node3D:
	return _thing(kind, at, 0.0)


func _thing(kind: String, at: Vector2, turn: float) -> Node3D:
	var spec: Array = MODELS[kind]
	return Look.add(self, spec[0], Vector3(at.x, 0, at.y) + (spec[2] as Vector3).rotated(Vector3.UP, turn), turn, spec[1])


func _lay_floors(pieces: Array) -> void:
	_fill(_floors, pieces.size(), _plane)
	for i in pieces.size():
		var r: Rect2 = pieces[i].rect
		var middle := r.get_center()
		_floors[i].position = Vector3(middle.x, 0, middle.y)
		_floors[i].scale = Vector3(r.size.x, 1, r.size.y)
		_floors[i].material_override = _surface(pieces[i].kind)


func _surface(kind: String) -> Material:
	if not _surfaces.has(kind):
		var spec: Array = FLOORS[kind]
		_surfaces[kind] = Look.world_surface(spec[0], spec[1], spec[2])
	return _surfaces[kind]


func _raise_walls(pieces: Array) -> void:
	_fill(_walls, pieces.size(), _box)
	_fill(_caps, pieces.size(), _box)
	for i in pieces.size():
		var r: Rect2 = pieces[i]
		var middle := r.get_center()
		_walls[i].position = Vector3(middle.x, WALL / 2.0, middle.y)
		_walls[i].scale = Vector3(r.size.x, WALL, r.size.y)
		_walls[i].material_override = _plaster
		_caps[i].position = Vector3(middle.x, WALL + 0.03, middle.y)
		_caps[i].scale = Vector3(r.size.x + 0.04, 0.06, r.size.y + 0.04)
		_caps[i].material_override = _wood


func _fill(pool: Array[MeshInstance3D], count: int, mesh: Mesh) -> void:
	while pool.size() < count:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		add_child(node)
		pool.append(node)
	for i in pool.size():
		pool[i].visible = i < count
