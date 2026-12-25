class_name Hill
extends Node3D
## 3D kopec s políčky, stánky, figurkami a kamerou.

const FIELD_COLORS := {
	"start": Color("f7ecd3"), "vrchol": Color("ffcf4a"), "vyplata": Color("6fbf4b"),
	"pokuta": Color("e0525f"), "klid": Color("8d86a8"), "huliva": Color("ff8a3d"),
}
const FIELD_TEXT := {"vyplata": "+3", "pokuta": "−3", "klid": "", "huliva": "H", "start": "", "vrchol": ""}

var _points: PackedVector3Array
var _pawns: Array[Pawn] = []
var _pos := [0, 0]
var _camera: Camera3D
var _follow := -1
var _angle := 0.0
var _decor := RandomNumberGenerator.new()


func _init(board: Board) -> void:
	_points = HillGeometry.points(board.top())
	_decor.seed = 11
	_build_sky()
	_build_terrain()
	_build_fields(board)
	_build_scenery()
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.position = Vector3(20, 13, 14)
	add_child(_camera)


func _ready() -> void:
	_camera.make_current()


func _process(delta: float) -> void:
	_angle += delta * 0.08
	var eye := Vector3(cos(_angle) * 20.0, 13.0, sin(_angle) * 20.0)
	var look := Vector3(0, 3.0, 0)
	if _follow >= 0:
		look = _pawns[_follow].position + Vector3(0, 0.8, 0)
		var a := atan2(look.z, look.x) + 0.35
		var r := Vector2(look.x, look.z).length() + 6.0
		eye = Vector3(cos(a) * r, look.y + 3.6, sin(a) * r)
		_angle = a
	var w := 1.0 - exp(-delta * 3.0)
	_camera.position = _camera.position.lerp(eye, w)
	var want := _camera.global_transform.looking_at(look, Vector3.UP).basis
	_camera.basis = _camera.basis.slerp(want, w).orthonormalized()


## player = -1 ukáže celý kopec.
func follow(player: int) -> void:
	_follow = player if player < _pawns.size() else -1


func set_pawns(ids: Array[String], positions: Array[int]) -> void:
	for p in _pawns:
		p.queue_free()
	_pawns.clear()
	_pos = positions.duplicate()
	for i in ids.size():
		var pawn := Pawn.new(ids[i], i)
		add_child(pawn)
		_pawns.append(pawn)
	_settle()


func pawn(player: int) -> Pawn:
	return _pawns[player]


func walk(player: int, from: int, to: int) -> void:
	_pos[player] = to
	for i in range(from + 1, to + 1):
		var goal := _spot(i, player, i == to)
		_face(player, i)
		_pawns[player].hop()
		var t := create_tween()
		t.tween_property(_pawns[player], "position", goal, 0.24)
		await t.finished
	_settle()


func _settle() -> void:
	for i in _pawns.size():
		_pawns[i].position = _spot(_pos[i], i, true)
		_face(i, _pos[i])


## Dvě figurky na stejném políčku se postaví vedle sebe.
func _spot(field: int, player: int, final: bool) -> Vector3:
	var p := _points[field] + Vector3(0, 0.1, 0)
	if final and _pawns.size() == 2 and _pos[0] == _pos[1]:
		p += Vector3(p.x, 0, p.z).normalized() * (0.42 if player == 0 else -0.42)
	return p


func _face(player: int, field: int) -> void:
	var out := _points[field]
	# Kouká ven z kopce, mírně po směru cesty, takže je vidět do obličeje.
	_pawns[player].rotation.y = atan2(out.x, out.z) - 0.35


func _build_sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("20143d")
	sky_mat.sky_horizon_color = Color("d9688a")
	sky_mat.ground_horizon_color = Color("c65f86")
	sky_mat.ground_bottom_color = Color("2a1a45")
	sky_mat.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a58fd6")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color("b0608c")
	env.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd0a0")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.rotation = Vector3(-0.75, 0.6, 0)
	add_child(sun)


func _build_terrain() -> void:
	const RINGS := 130
	const SEGMENTS := 180
	const RADIUS := 13.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		for seg in SEGMENTS + 1:
			var r := RADIUS * ring / RINGS
			var a := TAU * seg / SEGMENTS
			var h := HillGeometry.height_at(a, r)
			st.set_color(_ground_color(a, r, h))
			st.add_vertex(Vector3(cos(a) * r, h, sin(a) * r))
	for ring in RINGS:
		for seg in SEGMENTS:
			var i := ring * (SEGMENTS + 1) + seg
			var j := i + SEGMENTS + 1
			for k in [i, j, i + 1, i + 1, j, j + 1]:
				st.add_index(k)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	add_child(m)
	var plain := Shapes.cone(70, 70, 0.1)
	Shapes.add(self, plain, Color("41683c"), Vector3(0, -0.08, 0))


func _ground_color(a: float, r: float, h: float) -> Color:
	var low := Color("4d7a42").lerp(Color("7d7a8c"), smoothstep(1.8, 4.0, h))
	var base := low.lerp(Color("7a5aa6"), smoothstep(4.6, 6.8, h))
	var d := HillGeometry.path_distance(a, r)
	if d < 0.72 and r < HillGeometry.R_BOTTOM + 0.7:
		return Color("d8bd8c").lerp(Color("c9b3dc"), smoothstep(4.0, 8.0, h))
	var speckle := 0.94 + 0.12 * absf(sin(a * 37.0) * cos(r * 11.0))
	return Color(base.r * speckle, base.g * speckle, base.b * speckle)


func _build_fields(board: Board) -> void:
	var disc := Shapes.cone(0.6, 0.54, 0.12)
	for i in _points.size():
		var kind := board.fields[i]
		var p := _points[i]
		Shapes.add(self, disc, FIELD_COLORS[kind], p + Vector3(0, 0.04, 0), Vector3.ZERO,
				0.7 if kind in ["huliva", "vrchol"] else 0.12)
		if FIELD_TEXT[kind] != "":
			var l := _text(FIELD_TEXT[kind], 64, Ui.NIGHT, 0)
			l.position = p + Vector3(0, 0.115, 0)
			var out := Vector3(p.x, 0, p.z).normalized()
			l.basis = Basis(Vector3.UP.cross(out), -out, Vector3.UP)
			add_child(l)
	for s in board.stands:
		_build_stand(_points[s])
	_build_couch(_points[_points.size() - 1])


func _text(text: String, size: int, color: Color, outline := 12) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_size = outline
	l.outline_modulate = Ui.NIGHT
	return l


## Stánek s Palicí na vnitřní straně cesty, čelem ven.
func _build_stand(p: Vector3) -> void:
	var stand := Node3D.new()
	var out := Vector3(p.x, 0, p.z).normalized()
	stand.position = p - out * 0.95
	stand.rotation.y = atan2(out.x, out.z)
	add_child(stand)
	Shapes.add(stand, Shapes.box(Vector3(0.9, 0.5, 0.35)), Color("8a5a33"), Vector3(0, 0.25, 0))
	for s in [-1, 1]:
		Shapes.add(stand, Shapes.box(Vector3(0.06, 1.3, 0.06)), Color("5b3a22"), Vector3(0.42 * s, 0.65, 0))
	for i in 5:
		Shapes.add(stand, Shapes.box(Vector3(0.21, 0.06, 0.7)), Ui.ROSE if i % 2 == 0 else Ui.CREAM,
				Vector3(-0.42 + 0.21 * i, 1.32, 0.1), Vector3(0.3, 0, 0))
	Shapes.add(stand, Shapes.cone(0.05, 0.05, 0.4), Ui.GOLD, Vector3(0, 0.7, 0), Vector3.ZERO, 0.8)
	Shapes.add(stand, Shapes.ball(0.15), Ui.GOLD, Vector3(0, 0.95, 0), Vector3.ZERO, 0.8)
	var l := _text("PALICE", 40, Ui.GOLD)
	l.position = Vector3(0, 1.62, 0.1)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stand.add_child(l)


func _build_couch(p: Vector3) -> void:
	var couch := Node3D.new()
	couch.position = Vector3(0, HillGeometry.HEIGHT, 0)
	couch.rotation.y = atan2(p.x, p.z)
	add_child(couch)
	var red := Color("b23a52")
	Shapes.add(couch, Shapes.box(Vector3(1.7, 0.35, 0.8)), red, Vector3(0, 0.25, 0))
	Shapes.add(couch, Shapes.box(Vector3(1.7, 0.75, 0.25)), red.darkened(0.12), Vector3(0, 0.6, -0.4))
	for s in [-1, 1]:
		Shapes.add(couch, Shapes.box(Vector3(0.24, 0.55, 0.85)), red.lightened(0.08), Vector3(0.88 * s, 0.35, 0))
	var l := _text("GAUČ", 72, Ui.GOLD)
	l.position = Vector3(0, 1.7, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	couch.add_child(l)
	var lamp := OmniLight3D.new()
	lamp.light_color = Ui.GOLD
	lamp.light_energy = 2.0
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.0, 0.6)
	couch.add_child(lamp)


func _build_scenery() -> void:
	for i in 46:
		var a := _decor.randf() * TAU
		var r := _decor.randf_range(12.5, 24.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		match i % 4:
			0, 1:
				_tree(p, _decor.randf_range(0.8, 1.6))
			2:
				_hut(p, a)
			3:
				_block(Vector3(cos(a), 0, sin(a)) * _decor.randf_range(27.0, 38.0), a)


func _tree(p: Vector3, size: float) -> void:
	Shapes.add(self, Shapes.cone(0.12 * size, 0.1 * size, 0.8 * size), Color("6b4a2f"), p + Vector3(0, 0.4 * size, 0))
	for k in 3:
		Shapes.add(self, Shapes.cone((0.85 - k * 0.2) * size, 0.05, 0.9 * size),
				Color("3f7a3a").lightened(k * 0.07), p + Vector3(0, (0.95 + k * 0.5) * size, 0))


func _hut(p: Vector3, a: float) -> void:
	var hut := Node3D.new()
	hut.position = p
	hut.rotation.y = -a + PI / 2.0
	add_child(hut)
	var wall: Color = [Color("d9a066"), Color("8fb7c9"), Color("cf7f7f")][_decor.randi() % 3]
	Shapes.add(hut, Shapes.box(Vector3(1.6, 1.0, 1.3)), wall, Vector3(0, 0.5, 0))
	var roof := PrismMesh.new()
	roof.size = Vector3(1.9, 0.7, 1.6)
	Shapes.add(hut, roof, Color("7a3b34"), Vector3(0, 1.35, 0))
	Shapes.add(hut, Shapes.box(Vector3(0.36, 0.36, 0.04)), Ui.GOLD, Vector3(0.35, 0.6, 0.66), Vector3.ZERO, 1.2)


## Panelák s náhodně rozsvícenými okny.
func _block(p: Vector3, a: float) -> void:
	var block := Node3D.new()
	block.position = p
	block.rotation.y = -a - PI / 2.0
	add_child(block)
	var floors := _decor.randi_range(4, 8)
	Shapes.add(block, Shapes.box(Vector3(5.0, floors, 2.0)), Color("8b86a0"), Vector3(0, floors / 2.0, 0))
	var window := Shapes.box(Vector3(0.5, 0.45, 0.05))
	for y in floors:
		for x in 5:
			if _decor.randf() < 0.45:
				Shapes.add(block, window, Ui.GOLD, Vector3(-1.9 + x * 0.95, y + 0.55, 1.02), Vector3.ZERO, 1.2)
