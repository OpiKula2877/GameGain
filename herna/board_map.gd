class_name BoardMap
extends Node3D
## Základ mapy: políčka, stánky, figurky a kamera. Potomek určí cestu a postaví okolí.

const FIELD_COLORS := {
	"start": Color("f7ecd3"), "aktivita": Color("a04be0"), "vrchol": Color("ffb81f"), "vyplata": Color("4fa82f"),
	"pokuta": Color("d32f40"), "klid": Color("6a62a0"), "huliva": Color("ff7a1f"),
}
const FIELD_TEXT := {"aktivita": "!", "vyplata": "+3", "pokuta": "−3", "klid": "", "huliva": "H", "start": "", "vrchol": ""}

var _points: PackedVector3Array
var _pawns: Array[Pawn] = []
var _pos := [0, 0]
var _camera: Camera3D
var _prizes: Array[Node3D] = []
var _follow := -1
var _decor := RandomNumberGenerator.new()


## Neznámá mapa se otevře jako kopec.
static func create(id: String, board: Board) -> BoardMap:
	match id:
		"sidliste": return Estate.new(board)
		"valhala": return Valhalla.new(board)
	return Hill.new(board)


func _init(board: Board) -> void:
	_points = _path(board.top())
	_decor.seed = 11
	_build_surroundings()
	_build_fields(board)
	_build_scenery()
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_place_camera()


# --- Co dodá konkrétní mapa ---

## Středy políček od startu k cíli.
func _path(_length: int) -> PackedVector3Array:
	return PackedVector3Array()


## Vodorovný směr, kterým se políčko otáčí k divákovi. Čte se podle něj nápis a kouká figurka.
func _outward(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z).normalized()


## Kterým směrem se rozestoupí dvě figurky na jednom políčku.
func _beside(p: Vector3) -> Vector3:
	return _outward(p)


## Kam se u políčka p postaví stánek.
func _stand_place(p: Vector3) -> Vector3:
	return p - _outward(p)


## Obloha a terén, staví se před políčky.
func _build_surroundings() -> void:
	pass


## Ozdoby, staví se po políčkách a stáncích.
func _build_scenery() -> void:
	pass


## Věc v cíli, u posledního políčka.
func _build_goal(_p: Vector3) -> void:
	pass


func _place_camera() -> void:
	pass


## Odkud a kam se má kamera dívat: [oko, cíl].
func _view(_delta: float) -> Array[Vector3]:
	return [Vector3(0, 10, 10), Vector3.ZERO]


func _ready() -> void:
	_camera.make_current()


func _process(delta: float) -> void:
	for prize in _prizes:
		prize.rotate_y(delta * 0.9)
	var view := _view(delta)
	var w := 1.0 - exp(-delta * 3.0)
	_camera.position = _camera.position.lerp(view[0], w)
	var want := _camera.global_transform.looking_at(view[1], Vector3.UP).basis
	_camera.basis = _camera.basis.slerp(want, w).orthonormalized()


## player = -1 ukáže celou mapu.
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


## Figurka došla do cíle.
func arrive(player: int) -> void:
	_pawns[player].celebrate()


func _settle() -> void:
	for i in _pawns.size():
		_pawns[i].position = _spot(_pos[i], i, true)
		_face(i, _pos[i])


## Dvě figurky na stejném políčku se postaví vedle sebe.
func _spot(field: int, player: int, final: bool) -> Vector3:
	var p := _points[field] + Vector3(0, 0.1, 0)
	if final and _pawns.size() == 2 and _pos[0] == _pos[1]:
		p += _beside(p) * (0.42 if player == 0 else -0.42)
	return p


func _face(player: int, field: int) -> void:
	var out := _outward(_points[field])
	# Kouká k divákovi, mírně po směru cesty, takže je vidět do obličeje.
	_pawns[player].rotation.y = atan2(out.x, out.z) - 0.35


func _build_fields(board: Board) -> void:
	for i in _points.size():
		var kind := board.fields[i]
		var p := _points[i]
		_field(p, kind)
		if FIELD_TEXT[kind] != "":
			var l := _text(FIELD_TEXT[kind], 64, Ui.NIGHT, 0)
			if kind == "aktivita":
				# Tmavý nápis by na fialové zanikl.
				l.modulate = Color("fff3d6")
				l.font_size = 96
				l.outline_size = 14
			l.position = p + Vector3(0, 0.125, 0)
			var out := _outward(p)
			l.basis = Basis(Vector3.UP.cross(out), -out, Vector3.UP)
			add_child(l)
	for s in board.stands:
		_build_stand(_points[s])
	_build_goal(_points[_points.size() - 1])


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
	Look.paint(node, FIELD_COLORS[kind], 0.3 if kind in ["huliva", "vrchol"] else 0.06)


## Stánek s Palicí za cestou, čelem k divákovi.
func _build_stand(p: Vector3) -> void:
	var out := _outward(p)
	var stand := Look.add(self, "stanek", _stand_place(p), atan2(out.x, out.z), 0.78)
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
