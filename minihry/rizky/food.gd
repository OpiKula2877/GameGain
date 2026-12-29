class_name RizkyFood
extends Node3D
## Jídlo jednoho hráče ve vzduchu. Vyletuje zpoza pultu, rozkrojené půlky odletí na jeho věž.

const Logic := preload("res://minihry/rizky/logic.gd")
const WIDTH := 4.3
const TALL := 4.35
const FLOOR := 0.3
const SIZE := 0.98
const HALF_SECONDS := 0.62
const JUICE := {rizek = [Color("ffd27a"), Color("c87a20")], klobasa = [Color("ff7a5a"), Color("ffd0b8")],
		cibule = [Color("f4f7cc"), Color("c8d868")], buchta = [Color("fff4e0"), Color("3a3048")], budik = [Color("ffd34a"), Color("e8382e")]}

var _pieces := {}
var _halves: Array[Dictionary] = []


func flying() -> int:
	return _pieces.size()


func halves() -> int:
	return _halves.size()


## Místo z pravidel ve světě, vztažené k uzlu.
static func spot(at: Vector2) -> Vector3:
	return Vector3((at.x - 0.5) * WIDTH, FLOOR + at.y * TALL, 0)


static func turn(piece: Dictionary) -> Vector3:
	var spin := 1.5 if piece.id % 2 else -1.5
	if piece.kind == "budik":
		return Vector3(0, 0.3 * sin(piece.age * 3.0), 0.25 * sin(piece.age * 40.0))
	return Vector3(0.35 * sin(piece.id), 0.4 * sin(piece.age * 2.0 + piece.id), -piece.id * 1.7 - piece.age * spin)


func show_pieces(list: Array) -> void:
	var alive := {}
	for f: Dictionary in list:
		alive[f.id] = true
		if not _pieces.has(f.id):
			_pieces[f.id] = Look.add(self, "rizky_" + f.kind, Vector3.ZERO, 0.0, SIZE)
		var node: Node3D = _pieces[f.id]
		node.position = spot(Logic.place(f))
		node.rotation = turn(f)
	for id: int in _pieces.keys():
		if not alive.has(id):
			_pieces[id].queue_free()
			_pieces.erase(id)


## Rozkrojí kus. to je vršek věže v souřadnicích tohohle uzlu.
func slice(c: Dictionary, to: Vector3) -> void:
	var from := spot(c.at)
	var colors: Array[Color] = []
	colors.assign(JUICE[c.kind])
	Look.burst(self, from, colors, 34 if c.kind == "budik" else 18, 3.6, 0.1, false, 0.7)
	_slash(from, c.id)
	if c.kind == "budik":
		return
	for k: float in [-1.0, 1.0]:
		var node := Look.add(self, "rizky_%s_pul" % c.kind, from, 0.0, SIZE)
		_halves.append({node = node, from = from, to = to, side = k, turn = turn(c), age = 0.0})


## Krátký bílý šmik přes místo řezu.
func _slash(at: Vector3, id: int) -> void:
	var line := MeshInstance3D.new()
	line.mesh = Shapes.ball(0.5, 1.0)
	line.material_override = Shapes.material(Color("fffdf2"), 2.0)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.position = at + Vector3(0, 0, 0.35)
	line.rotation.z = -0.5 + 0.35 * (id % 4)
	line.scale = Vector3(0.4, 0.09, 0.05)
	add_child(line)
	var t := create_tween()
	t.tween_property(line, "scale", Vector3(2.7, 0.07, 0.05), 0.07)
	t.tween_property(line, "scale", Vector3(3.0, 0.0, 0.05), 0.13)
	t.tween_callback(line.queue_free)


func _process(delta: float) -> void:
	for h in _halves:
		h.age += delta / HALF_SECONDS
		var t: float = minf(1.0, h.age)
		var apart := sin(minf(1.0, t * 1.25) * PI) * 0.75
		h.node.position = (h.from as Vector3).lerp(h.to, t * t) + Vector3(h.side * apart, sin(t * PI) * 0.7, 0.1)
		h.node.rotation = h.turn + Vector3(t * 3.0, 0, -h.side * t * 3.4)
		# Pravá půlka je levá obrácená zrcadlově.
		h.node.scale = Vector3(-h.side, 1, 1) * SIZE * (1.0 - 0.35 * t)
		if t >= 1.0:
			h.node.queue_free()
	_halves = _halves.filter(func(h: Dictionary) -> bool: return h.age < 1.0)
