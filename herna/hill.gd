class_name Hill
extends Node3D
## 3D kopec s políčky, stánky, figurkami a kamerou.

const FIELD_COLORS := {
	"start": Color("f7ecd3"), "vrchol": Color("ffb81f"), "vyplata": Color("4fa82f"),
	"pokuta": Color("d32f40"), "klid": Color("6a62a0"), "huliva": Color("ff7a1f"),
}
const FIELD_TEXT := {"vyplata": "+3", "pokuta": "−3", "klid": "", "huliva": "H", "start": "", "vrchol": ""}

var _points: PackedVector3Array
var _pawns: Array[Pawn] = []
var _pos := [0, 0]
var _camera: Camera3D
var _prizes: Array[Node3D] = []
var _field_looks := {}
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
	# Přisvítí figurky, když stojí ve stínu kopce.
	var torch := OmniLight3D.new()
	torch.light_color = Color("ffe6c8")
	torch.light_energy = 1.1
	torch.light_specular = 0.15
	torch.omni_range = 9.0
	torch.omni_attenuation = 0.6
	_camera.add_child(torch)


func _ready() -> void:
	_camera.make_current()


func _process(delta: float) -> void:
	for prize in _prizes:
		prize.rotate_y(delta * 0.9)
	_angle += delta * 0.08
	var eye := Vector3(cos(_angle) * 20.0, 13.0, sin(_angle) * 20.0)
	var look := Vector3(0, 3.0, 0)
	if _follow >= 0:
		look = _pawns[_follow].position + Vector3(0, 0.8, 0)
		var a := atan2(look.z, look.x) + 0.35
		var r := Vector2(look.x, look.z).length() + 5.3
		eye = Vector3(cos(a) * r, look.y + 3.1, sin(a) * r)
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
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Look.sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9b4dc")
	env.ambient_light_energy = 0.6
	env.ambient_light_sky_contribution = 0.25
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color("a78bb0")
	env.fog_density = 0.0045
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd9ae")
	sun.light_energy = 2.3
	sun.light_angular_distance = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 55.0
	sun.look_at_from_position(Vector3(-0.62, 0.62, -0.76), Vector3.ZERO)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("a9b8ff")
	fill.light_energy = 0.4
	fill.light_specular = 0.0
	fill.look_at_from_position(Vector3(0.7, 0.5, 0.6), Vector3.ZERO)
	add_child(fill)


func _build_terrain() -> void:
	add_child(Ground.new(_decor))
	var flies := Look.fireflies(110, Vector3(13, 3.0, 13))
	flies.position.y = 3.6
	add_child(flies)


func _build_fields(board: Board) -> void:
	for i in _points.size():
		var kind := board.fields[i]
		var p := _points[i]
		_field(p, kind)
		if FIELD_TEXT[kind] != "":
			var l := _text(FIELD_TEXT[kind], 64, Ui.NIGHT, 0)
			l.position = p + Vector3(0, 0.125, 0)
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


## Kámen s barevnou plochou.
func _field(p: Vector3, kind: String) -> void:
	var node := Look.add(self, "pole", p + Vector3(0, -0.06, 0), p.x * 7.0)
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name == "pole":
				m.set_surface_override_material(i, _field_material(kind))


func _field_material(kind: String) -> StandardMaterial3D:
	if not _field_looks.has(kind):
		var source := StandardMaterial3D.new()
		source.albedo_color = FIELD_COLORS[kind]
		var m := Look.surface("pole", source)
		m.roughness = 0.8
		m.metallic_specular = 0.25
		m.emission_enabled = true
		m.emission = FIELD_COLORS[kind]
		m.emission_energy_multiplier = 0.3 if kind in ["huliva", "vrchol"] else 0.06
		_field_looks[kind] = m
	return _field_looks[kind]


## Stánek s Palicí na vnitřní straně cesty, čelem ven.
func _build_stand(p: Vector3) -> void:
	var out := Vector3(p.x, 0, p.z).normalized()
	var stand := Look.add(self, "stanek", p - out * 1.0, atan2(out.x, out.z), 0.78)
	stand.set_meta("big", 0.9)
	var prize := Look.add(stand, "palice", Vector3(0, 0.74, 0.12), 0.0, 1.15)
	_prizes.append(prize)
	var sign_text := _text("PALICE", 44, Ui.GOLD)
	sign_text.pixel_size = 0.0042
	sign_text.position = Vector3(0, 0.32, 0.41)
	stand.add_child(sign_text)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffd070")
	lamp.light_energy = 1.6
	lamp.omni_range = 2.4
	lamp.position = Vector3(0, 1.45, 0.4)
	stand.add_child(lamp)


func _build_couch(p: Vector3) -> void:
	var couch := Look.add(self, "gauc", Vector3(0, HillGeometry.HEIGHT, 0), atan2(p.x, p.z), 1.15)
	var l := _text("GAUČ", 72, Ui.GOLD)
	l.position = Vector3(0, 1.45, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	couch.add_child(l)
	var lamp := OmniLight3D.new()
	lamp.light_color = Ui.GOLD
	lamp.light_energy = 0.6
	lamp.light_specular = 0.1
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.0, 0.6)
	couch.add_child(lamp)


func _on_ground(a: float, r: float) -> Vector3:
	return Vector3(cos(a) * r, Ground.height(a, r) - 0.03, sin(a) * r)


func _build_scenery() -> void:
	_build_village()
	_build_forest()
	_build_hillside()


## Chaty s plotem a za nimi paneláky.
func _build_village() -> void:
	for i in 9:
		var a := TAU * i / 9.0 + _decor.randf_range(-0.18, 0.18)
		var r := _decor.randf_range(19.0, 22.0)
		var hut := Look.add(self, "chata", _on_ground(a, r), PI / 2.0 - a + PI + _decor.randf_range(-0.4, 0.4), 1.35)
		hut.set_meta("big", 1.4)
		var smoke := Look.smoke(0.42, 14, 5.0)
		smoke.position = Vector3(0.32, 1.78, -0.22)
		hut.add_child(smoke)
		for k: int in [-1, 0, 1]:
			var fa := a + 0.082 * k + 0.02
			Look.add(self, "plot", _on_ground(fa, r - 2.3), PI / 2.0 - fa, 1.15)
	for i in 11:
		var a := TAU * i / 11.0 + _decor.randf_range(-0.16, 0.16)
		Look.add(self, "panelak", _on_ground(a, _decor.randf_range(32.0, 40.0)), PI / 2.0 - a + PI,
				_decor.randf_range(1.7, 2.5))


func _build_forest() -> void:
	for i in 150:
		var a := _decor.randf() * TAU
		var r := _decor.randf_range(17.4, 29.0) if i < 80 else _decor.randf_range(28.0, 60.0)
		var kind := "jedle" if _decor.randf() < 0.5 else "strom"
		if _taken(a, r, 1.5):
			continue
		Look.add(self, kind, _on_ground(a, r), _decor.randf() * TAU, _decor.randf_range(0.9, 1.75))


## Drobnosti u cesty: kameny, houby, keře, kytky a lampiony.
func _build_hillside() -> void:
	var kinds := ["kamen", "houba", "ker", "konopi", "houba", "konopi", "kamen"]
	for i in 420:
		var a := _decor.randf() * TAU
		var r := _decor.randf_range(2.6, 17.0)
		var kind: String = kinds[i % kinds.size()]
		var size := _decor.randf_range(0.45, 0.9) * (0.75 if kind == "konopi" else 1.0)
		if HillGeometry.path_distance(a, r) < 0.95 + 0.4 * size or _taken(a, r, 0.8) or _steep(a, r) or _near_field(a, r):
			continue
		Look.add(self, kind, _on_ground(a, r), _decor.randf() * TAU, size)
	for i in range(2, _points.size() - 1, 6):
		var p := (_points[i] + _points[i + 1]) / 2.0
		var a := atan2(p.z, p.x)
		var r := Vector2(p.x, p.z).length() + 0.8
		var post := Look.add(self, "lucerna", _on_ground(a, r), PI - a, 0.85)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ff9a4a")
		lamp.light_energy = 1.3
		lamp.omni_range = 2.8
		lamp.position = Vector3(0.28, 0.95, 0)
		post.add_child(lamp)


func _steep(a: float, r: float) -> bool:
	return Ground.slope(a, r) > 0.7


func _near_field(a: float, r: float) -> bool:
	for p in _points:
		if Vector2(cos(a) * r - p.x, sin(a) * r - p.z).length() < 1.0:
			return true
	return false


## Stojí tu už stánek nebo chata?
func _taken(a: float, r: float, gap: float) -> bool:
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	for node in get_children():
		if node is Node3D and node.has_meta("big"):
			var q: Vector3 = (node as Node3D).position
			if Vector2(p.x - q.x, p.z - q.z).length() < gap + float(node.get_meta("big")):
				return true
	return false
