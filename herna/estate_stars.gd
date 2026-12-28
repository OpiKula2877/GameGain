class_name EstateStars
extends Node3D
## Zlaté hvězdy nad políčky s aktivitou. Pohupují se a figurce uhnou.

const HEIGHT := 1.08
const SIZE := 0.34

var _pawns: Array[Pawn]
var _stars: Array[Node3D] = []
var _homes: PackedVector3Array = []
var _shown: PackedFloat32Array = []
var _time := 0.0
var _mesh: ArrayMesh


## Pole figurek patří mapě, hvězdy se do něj jen dívají.
func _init(pawns: Array[Pawn]) -> void:
	_pawns = pawns


## Před stánkem visí hvězda vedle políčka, ať nezakrývá Palici.
func add_star(field: Vector3, stands: Array[Vector3]) -> void:
	var home := field + Vector3(0, HEIGHT, 0)
	for shift: float in [0.0, -1.0, 1.0]:
		var x := field.x + shift
		if not stands.any(func(s: Vector3) -> bool: return absf(s.x - x) < 0.95 and field.z - s.z > 0.0 \
				and field.z - s.z < 2.0 and absf(s.y - field.y) < 1.5):
			home.x = x
			break
	var star := _make()
	star.position = home
	add_child(star)
	_stars.append(star)
	_homes.append(home)
	_shown.append(1.0)


## Čím se políčko označí. Jiná mapa má vlastní znamení.
func _make() -> Node3D:
	if _mesh == null:
		_mesh = _star_mesh()
	var star := MeshInstance3D.new()
	star.mesh = _mesh
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.set_meta("decor", "hvezda")
	return star


func _process(delta: float) -> void:
	_time += delta
	for i in _stars.size():
		_shown[i] = move_toward(_shown[i], 0.0 if _occupied(_homes[i]) else 1.0, delta * 5.0)
		var star := _stars[i]
		star.visible = _shown[i] > 0.01
		star.scale = Vector3.ONE * maxf(_shown[i], 0.01)
		star.position.y = _homes[i].y + 0.06 * sin(_time * 2.0 + i)
		# Jen se natáčí ze strany na stranu, z boku by hvězda nebyla poznat.
		star.rotation.y = 0.85 * sin(_time * 1.1 + i * 0.8)


func _occupied(home: Vector3) -> bool:
	for p in _pawns:
		var away := p.position - home
		if absf(away.y) < 2.2 and Vector2(away.x, away.z).length() < 0.95:
			return true
	return false


## Broušená pěticípá hvězda s hrotem vpředu i vzadu.
static func _star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 10:
		var a := _corner(i)
		var b := _corner(i + 1)
		for v: Vector3 in [Vector3(0, 0, 0.13), b, a, Vector3(0, 0, -0.13), a, b]:
			st.add_vertex(v)
	st.generate_normals()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffc21f")
	gold.roughness = 0.35
	gold.emission_enabled = true
	gold.emission = Color("ff9d00")
	gold.emission_energy_multiplier = 0.75
	st.set_material(gold)
	return st.commit()


static func _corner(i: int) -> Vector3:
	var turn := PI / 2 + TAU * i / 10.0
	return Vector3(cos(turn), sin(turn), 0) * (SIZE if i % 2 == 0 else SIZE * 0.5)
