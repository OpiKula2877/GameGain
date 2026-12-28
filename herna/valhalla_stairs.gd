class_name ValhallaStairs
extends Node3D
## Zděné schodiště z moře až k bráně. Pod každým políčkem je rovný stupeň, převýšení berou schody mezi nimi.

const FLAT := 0.66
const RISER := 0.2
const HALF := 1.0
## Kam sahá široký okraj cesty a kam schody před bránou.
const LEDGE := 1.92
const TURN_LEDGE := 2.45
const GRAND := 2.6
const LIFT := 0.05
const SEA := -2.6
const SAMPLE := 0.2
const YARD := Rect2(-5.5, -22.0, 11.0, 8.45)

var _tops := _tool()
var _walls := _tool()
var _curbs := _tool()
var _wood := _tool()


## Rovné kusy cesty: [od, do, výška].
static func treads(length: int) -> Array[Array]:
	var spots := ValhallaGeometry.spots(length)
	var out: Array[Array] = []
	var from := 0.0
	for i in length:
		var y0 := ValhallaGeometry.at(spots[i]).y
		var rise := ValhallaGeometry.at(spots[i + 1]).y - y0
		if rise < 0.02:
			continue
		var risers := ceili(rise / RISER)
		var a := spots[i] + FLAT
		var b := spots[i + 1] - FLAT
		for k in risers:
			var s := (a + b) / 2.0 if risers == 1 else lerpf(a, b, k / float(risers - 1))
			out.append([from, s, y0 + rise * k / risers])
			from = s
	out.append([from, ValhallaGeometry.total(), ValhallaGeometry.Y_TOP])
	return out


func _init(length: int) -> void:
	for tread in treads(length):
		for part in ValhallaGeometry.parts():
			var from := maxf(tread[0], part[1])
			var to := minf(tread[1], part[2])
			if to - from > 0.001:
				_piece(part[0], from, to, tread[2] + LIFT)
	for part in ValhallaGeometry.parts():
		if part[0] == "zatacka":
			_core(part[3], ValhallaGeometry.at(part[1]).y + LIFT)
	var landing := ValhallaGeometry.row_z(4) + HALF
	_block(Rect2(-ValhallaGeometry.TURN, landing - 2.46, ValhallaGeometry.TURN + GRAND, 2.46), ValhallaGeometry.Y_LANDING + LIFT)
	_block(YARD, ValhallaGeometry.Y_TOP + LIFT)
	_commit(_tops, Look.world_surface("dlazba", 0.36, Color("b4c4dc")))
	_commit(_walls, Look.world_surface("cihly", 0.27, Color("7387a6")))
	_commit(_curbs, Look.world_surface("omitka", 0.8, Color("dbe8f7")))
	_commit(_wood, Look.world_surface("drevo", 0.8, Color("c08a5c")))
	_piles()


func _piece(kind: String, from: float, to: float, y: float) -> void:
	if kind == "molo":
		_strip(_wood, _wood, from, to, y, -HALF, HALF, y - 0.16)
		return
	if kind == "vzhuru":
		_strip(_tops, _walls, from, to, y, -GRAND, GRAND, SEA)
		for side: float in [-1.0, 1.0]:
			_strip(_curbs, _curbs, from, to, y + 0.3, minf(side * GRAND, side * (GRAND + 0.3)), maxf(side * GRAND, side * (GRAND + 0.3)), SEA)
		return
	var middle := (from + to) / 2.0
	var heading := ValhallaGeometry.heading(middle)
	var out := ValhallaGeometry.ledge(middle)
	var side := signf(Vector2(-heading.z, heading.x).dot(Vector2(out.x, out.z)))
	if kind == "podesta":
		# Podestu pod bránou dělá zděný kvádr, tady jen případný první schod nad ní.
		if y > ValhallaGeometry.Y_LANDING + LIFT + 0.02:
			_strip(_tops, _walls, from, to, y, -HALF, HALF, SEA)
		return
	var far := side * (TURN_LEDGE if kind == "zatacka" else LEDGE)
	_strip(_tops, _walls, from, to, y, minf(-side * HALF, far), maxf(-side * HALF, far), SEA)
	# Obruba je na straně k divákovi, v zatáčce po vnějším okraji.
	var edge := far if kind == "zatacka" else -side * HALF
	var grow := 0.14 * signf(edge)
	_strip(_curbs, _curbs, from, to, y + 0.1, minf(edge, edge + grow), maxf(edge, edge + grow), y - 0.32)


## Střed zatáčky, kolem kterého se cesta otáčí.
func _core(middle: Vector3, y: float) -> void:
	var disc := CylinderMesh.new()
	var r := ValhallaGeometry.TURN - HALF + 0.02
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = y + 0.16 - SEA
	disc.radial_segments = 32
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.material_override = Look.world_surface("beton", 0.5, Color("c3d2e6"))
	node.position = Vector3(middle.x, (y + 0.16 + SEA) / 2.0, middle.z)
	add_child(node)


## Zděný kvádr od moře do výšky y, area je v rovině x, z.
func _block(area: Rect2, y: float) -> void:
	var a := Vector3(area.position.x, y, area.position.y)
	var b := Vector3(area.end.x, y, area.position.y)
	var c := Vector3(area.position.x, y, area.end.y)
	var d := Vector3(area.end.x, y, area.end.y)
	_quad(_tops, a, b, c, d)
	_side(_walls, c, d, SEA)
	_side(_walls, b, a, SEA)
	_side(_walls, a, c, SEA)
	_side(_walls, d, b, SEA)


## Kůly pod molem.
func _piles() -> void:
	var piles := Tubes.new(Look.world_surface("drevo", 0.8, Color("8a5f3f")))
	var x := ValhallaGeometry.PIER_LEFT + 0.2
	while x < ValhallaGeometry.PIER_RIGHT:
		for z: float in [-HALF - 0.06, HALF + 0.06]:
			var at := Vector3(x, 0.42 if z < 0.0 else 0.2, ValhallaGeometry.Z_FIRST + z)
			piles.add(Vector3(at.x, SEA, at.z), at, 0.12)
		x += 1.55
	piles.finish()
	add_child(piles)


static func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _commit(st: SurfaceTool, material: Material) -> void:
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = material
	m.set_meta("decor", "schody")
	add_child(m)


## Pás podél cesty mezi bočními odstupy left a right s boky až do výšky bottom.
func _strip(top: SurfaceTool, wall: SurfaceTool, from: float, to: float, y: float, left: float, right: float, bottom: float) -> void:
	var n := maxi(1, ceili((to - from) / SAMPLE))
	for i in n:
		var s0 := lerpf(from, to, i / float(n))
		var s1 := lerpf(from, to, (i + 1) / float(n))
		var a := _edge(s0, left, y)
		var b := _edge(s0, right, y)
		var c := _edge(s1, left, y)
		var d := _edge(s1, right, y)
		_quad(top, a, c, b, d)
		_side(wall, c, a, bottom)
		_side(wall, b, d, bottom)
		if i == 0:
			_side(wall, a, b, bottom)
		if i == n - 1:
			_side(wall, d, c, bottom)


static func _edge(s: float, side: float, y: float) -> Vector3:
	var p := ValhallaGeometry.at(s)
	var h := ValhallaGeometry.heading(s)
	return Vector3(p.x - h.z * side, y, p.z + h.x * side)


## Svislá stěna pod hranou a–b.
func _side(st: SurfaceTool, a: Vector3, b: Vector3, bottom: float) -> void:
	_quad(st, a, b, Vector3(a.x, bottom, a.z), Vector3(b.x, bottom, b.z))


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal := (d - a).cross(b - a).normalized()
	var points: Array[Vector3] = [a, b, d, a, d, c]
	for p in points:
		st.set_normal(normal)
		st.set_uv(Vector2(p.x + p.z, p.y))
		st.add_vertex(p)
