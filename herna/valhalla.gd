class_name Valhalla
extends BoardMap
## Schody do Valhaly: z mola ve fjordu po kamenném schodišti ke zlaté bráně.
## Kdo přijde první, tomu se brána otevře a za ní stojí obří brko.

const EYE := Vector3(0, 2.7, 6.0)
const AIM := Vector3(0, 0.95, 0)
## Nahoře kamera couvne, aby se vešla celá brána.
const GATE_EYE := Vector3(0, 2.7, 11.4)
const GATE_AIM := Vector3(0, 3.35, 0)
const OVERVIEW_EYE := Vector3(0, 17.5, 25.5)
const OVERVIEW_AIM := Vector3(0, 6.6, -4.0)
const SWAY := 0.14
const STAND := 1.42

var gate: ValhallaGate

var _length: int
var _time := 0.0
var _markers: Array[Node3D] = []
var _hammers: ValhallaHammers


func _init(board: Board) -> void:
	_length = board.top()
	super(board)
	_hammers = ValhallaHammers.new(_pawns)
	add_child(_hammers)
	var stands: Array[Vector3] = []
	for s in board.stands:
		stands.append(_stand_place(_points[s]))
	for i in board.fields.size():
		if board.fields[i] == "aktivita":
			_hammers.add_star(_points[i], stands)
	var decor := ValhallaDecor.new(_length, board.stands, stands, _decor)
	add_child(decor)
	add_child(ValhallaLife.new(decor))


func _path(length: int) -> PackedVector3Array:
	return ValhallaGeometry.points(length)


func _outward(_p: Vector3) -> Vector3:
	return Vector3.BACK


func _beside(_p: Vector3) -> Vector3:
	return Vector3.RIGHT


## Figurka se natočí trochu po směru chůze, ale obličej zůstane vidět.
func _face(player: int, field: int) -> void:
	var s := ValhallaGeometry.total() * field / _length
	_pawns[player].rotation.y = 0.35 * signf(snappedf(ValhallaGeometry.heading(s).x, 0.3))


func _build_surroundings() -> void:
	add_child(ValhallaSky.new())
	add_child(ValhallaStairs.new(_length))


func _field(p: Vector3, kind: String) -> void:
	var node := Look.shadowless(Look.add(self, "valhala_pole", p + Vector3(0, -0.055, 0), p.x * 1.3))
	var color: Color = FIELD_COLORS[kind]
	if kind == "klid":
		color = Color("4a7fd0")
	Look.paint(node, color, 0.45 if kind != "start" else 0.25)
	Look.tint(node, "krouzek", Color("ffc21f") if kind == "aktivita" else color.lightened(0.3), 1.6)


## Na širokém okraji cesty, na schodech před bránou vedle políčka.
func _stand_place(p: Vector3) -> Vector3:
	var s := ValhallaGeometry.total() * _points.find(p) / _length
	var out := ValhallaGeometry.ledge(s)
	# Stánek je širší než hlubší, vedle políčka potřebuje víc místa než za ním.
	return p + out * (STAND + 0.45 * absf(out.x)) + Vector3(0, ValhallaStairs.LIFT, 0)


func _build_goal(_p: Vector3) -> void:
	gate = ValhallaGate.new()
	gate.position = ValhallaGeometry.GATE + Vector3(0, ValhallaStairs.LIFT, 0)
	add_child(gate)


# --- Brána ---

func open_gates() -> void:
	await gate.open()


## Brána se otevře a kdo k ní došel, slaví.
func arrive(player: int) -> void:
	await open_gates()
	await super(player)


# --- Figurky a kamera ---

func set_pawns(ids: Array[String], positions: Array[int]) -> void:
	super(ids, positions)
	if positions.has(_length) and not gate.is_open():
		gate.open_now()
	_markers.clear()
	for i in _pawns.size():
		var tip := Shapes.add(_pawns[i], Shapes.cone(0.0, 0.26, 0.42), Ui.PLAYER[i], Vector3(0, 2.0, 0), Vector3.ZERO, 1.6)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.set_meta("glow", true)
		_markers.append(tip)


func _process(delta: float) -> void:
	_time += delta
	# V celkovém pohledu ukazuje na figurky šipka, zblízka by překážela.
	for i in _markers.size():
		_markers[i].visible = _follow < 0
		_markers[i].position.y = 2.0 + 0.12 * sin(_time * 4.0 + i * 1.5)
	super(delta)


func _place_camera() -> void:
	_camera.look_at_from_position(OVERVIEW_EYE, OVERVIEW_AIM)
	# Přisvítí obličeje, měsíc na ně sám nestačí.
	var torch := OmniLight3D.new()
	torch.light_color = Color("ffe8d0")
	torch.light_energy = 1.3
	torch.light_specular = 0.1
	torch.omni_range = 9.0
	torch.omni_attenuation = 0.7
	_camera.add_child(torch)


func _view(_delta: float) -> Array[Vector3]:
	if _follow < 0:
		return [OVERVIEW_EYE.rotated(Vector3.UP, SWAY * sin(_time * 0.11)), OVERVIEW_AIM]
	return Valhalla.follow_view(_pawns[_follow].position)


## Kamera stojí před figurkou na straně diváka, nahoře ukáže i bránu.
static func follow_view(pawn_pos: Vector3) -> Array[Vector3]:
	var top := smoothstep(ValhallaGeometry.Z_TOP + 4.0, ValhallaGeometry.Z_TOP + 0.3, pawn_pos.z)
	return [pawn_pos + EYE.lerp(GATE_EYE, top), pawn_pos + AIM.lerp(GATE_AIM, top)]
