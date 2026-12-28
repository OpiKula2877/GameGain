class_name EstatePath
extends Node3D
## Chodník a schody pod políčky. Pod každým políčkem je rovné odpočívadlo, převýšení berou schody mezi nimi.

const FLAT := 0.66
const RISER := 0.17
const WIDTH := 1.8
const FLIGHT_WIDTH := 1.5
const SAMPLE := 0.16


## Rovné kusy cesty: [od, do, výška].
static func treads(length: int) -> Array[Array]:
	var spots := EstateGeometry.spots(length)
	var out: Array[Array] = []
	var from := 0.0
	for i in length:
		var y0 := EstateGeometry.at(spots[i]).y
		var y1 := EstateGeometry.at(spots[i + 1]).y
		var rise := y1 - y0
		if rise < 0.02:
			continue
		var risers := ceili(rise / RISER)
		var a := spots[i] + FLAT
		var b := spots[i + 1] - FLAT
		for k in risers:
			var s := (a + b) / 2.0 if risers == 1 else lerpf(a, b, k / float(risers - 1))
			out.append([from, s, y0 + rise * k / risers])
			from = s
	out.append([from, EstateGeometry.total(), EstateGeometry.at(EstateGeometry.total()).y])
	return out


## Na podlaze lešení se chodí po prknech, zvláštní chodník tam není.
static func on_deck(s: float) -> bool:
	if EstateGeometry.section(s) != "leseni":
		return false
	var p := EstateGeometry.at(s)
	return p.x > EstateGeometry.DECK_LEFT + 0.05 and p.x < EstateGeometry.DECK_RIGHT - 0.05


func _init(length: int) -> void:
	var paving := _tool()
	var curb := _tool()
	var wood := _tool()
	var edge := _tool()
	for t in treads(length):
		var section := EstateGeometry.section((t[0] + t[1]) / 2.0)
		if section in ["zastavka", "dvur", "pasaz"]:
			_strip(paving, t, -WIDTH / 2, WIDTH / 2, 0.05, 1.0)
			_strip(curb, t, -WIDTH / 2 - 0.1, -WIDTH / 2, 0.09, 1.0)
			_strip(curb, t, WIDTH / 2, WIDTH / 2 + 0.1, 0.09, 1.0)
		elif section == "strecha":
			# Pódium s gaučem má vlastní prkna.
			if t[2] < EstateGeometry.Y_GOAL - 0.03:
				_strip(wood, t, -FLIGHT_WIDTH / 2, FLIGHT_WIDTH / 2, 0.05, 0.12)
		else:
			_strip(wood, t, -FLIGHT_WIDTH / 2, FLIGHT_WIDTH / 2, 0.04, 0.07, true)
			_strip(edge, [t[0], minf(t[0] + 0.07, t[1]), t[2]], -FLIGHT_WIDTH / 2, FLIGHT_WIDTH / 2, 0.047, 0.08, true)
	var stone := ShaderMaterial.new()
	stone.shader = load("res://herna/shadery/mokro.gdshader")
	for pair: Array in [["color_map", "barva"], ["normal_map", "normal"], ["orm_map", "orm"]]:
		stone.set_shader_parameter(pair[0], Look.texture("dlazba", pair[1]))
	stone.set_shader_parameter("large", Look.texture("omitka", "barva"))
	stone.set_shader_parameter("by_uv", true)
	stone.set_shader_parameter("repeat", 1.0 / WIDTH)
	stone.set_shader_parameter("tint", Color("d9c7c4"))
	stone.set_shader_parameter("wet", 0.25)
	_commit(paving, stone)
	_commit(curb, Look.world_surface("beton", 0.6, Color("b9aec2")))
	_commit(wood, Look.world_surface("drevo", 0.9, Color("d9a468")))
	_commit(edge, Look.world_surface("omitka", 1.0, Color("ffc02a")))


func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _commit(st: SurfaceTool, material: Material) -> void:
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = material
	m.set_meta("decor", "cesta")
	add_child(m)


## Pás podél cesty mezi bočními odstupy left a right, tlustý depth.
func _strip(st: SurfaceTool, tread: Array, left: float, right: float, lift: float, depth: float, skip_decks := false) -> void:
	var n := maxi(1, ceili((tread[1] - tread[0]) / SAMPLE))
	var y: float = tread[2] + lift
	for i in n:
		var s0 := lerpf(tread[0], tread[1], i / float(n))
		var s1 := lerpf(tread[0], tread[1], (i + 1) / float(n))
		if skip_decks and on_deck((s0 + s1) / 2.0):
			continue
		var a := _edge(s0, left, y)
		var b := _edge(s0, right, y)
		var c := _edge(s1, left, y)
		var d := _edge(s1, right, y)
		var down := Vector3.DOWN * depth
		_quad(st, a, b, c, d, [Vector2(s0, left), Vector2(s0, right), Vector2(s1, left), Vector2(s1, right)])
		_quad(st, c, c + down, a, a + down)
		_quad(st, b, b + down, d, d + down)
		if i == 0:
			_quad(st, a, a + down, b, b + down)
		if i == n - 1:
			_quad(st, d, d + down, c, c + down)


static func _edge(s: float, side: float, y: float) -> Vector3:
	var p := EstateGeometry.at(s)
	var h := EstateGeometry.heading(s)
	return Vector3(p.x - h.z * side, y, p.z + h.x * side)


## Čtverec a-b-d-c, viditelný ze strany, odkud jde a, c, d, b po směru hodin.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv := []) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var points := [a, c, b, b, c, d]
	var order := [0, 2, 1, 1, 2, 3]
	for i in 6:
		st.set_normal(normal)
		st.set_uv(uv[order[i]] if uv.size() == 4 else Vector2(points[i].x + points[i].z, points[i].y))
		st.add_vertex(points[i])
