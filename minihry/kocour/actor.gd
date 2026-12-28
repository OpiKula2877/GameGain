class_name KocourActor
extends Node3D
## Hráč v plyšové čepici. Podle role má uši a ocas kocoura, nebo myši. Kocourovi svítí oči.

const CAT_SIZE := 1.2
const MOUSE_SIZE := 0.86

var pawn: Pawn
var role := ""

var _player: int
var _costume := {}
var _tails := {}
var _label: Label3D
var _shown := 1.0
var _age := 0.0
var _leap := 0.0


func _init(player: int, figure: Pawn, label: Label3D) -> void:
	_player = player
	pawn = figure
	_label = label
	add_child(pawn)


func _ready() -> void:
	for spec: Array in [["kocour", "kocour_kukla", "kocour_ocas", Vector3(0, 0.27, -0.22)], ["mys", "kocour_usi", "kocour_ocasek", Vector3(0, 0.26, -0.22)]]:
		var hood := pawn.wear(spec[1], 1.05)
		hood.position += Vector3(0, -0.05, 0.0)
		var tail := Look.add(pawn, spec[2], spec[3])
		pawn.hold(tail)
		for part: Node3D in [hood, tail]:
			Look.paint(part, Ui.PLAYER[_player])
			part.visible = false
		_costume[spec[0]] = hood
		_tails[spec[0]] = tail


## Převlékne se. Vrátí, jestli se něco změnilo.
func dress(to: String) -> bool:
	if role == to:
		return false
	role = to
	for key: String in _costume:
		_costume[key].visible = key == role
		_tails[key].visible = key == role
	return true


func place(at: Vector2, facing: Vector2, speed: float, leaping: bool, delta: float) -> void:
	_leap = move_toward(_leap, float(leaping), delta * 7.0)
	pawn.position = Vector3(at.x, sin(_leap * PI * 0.5) * 0.45, at.y)
	pawn.face(facing, delta, 22.0)
	pawn.stride(speed * 0.9, delta)


## Zjeví se nebo zmizí krátkým smrsknutím. label je název role nad hlavou.
func show_up(visible_now: bool, label: String, delta: float) -> void:
	_age += delta
	_shown = move_toward(_shown, float(visible_now), delta * 8.0)
	visible = _shown > 0.02
	pawn.scale = Vector3.ONE * (CAT_SIZE if role == "kocour" else MOUSE_SIZE) * maxf(_shown, 0.02)
	_label.visible = label != "" and visible
	_label.text = label
	_label.position = pawn.position + Vector3(0, 2.25 if role == "kocour" else 1.85, 0)
	if _tails.has(role):
		_tails[role].rotation = Vector3(0, sin(_age * 3.0) * 0.45, sin(_age * 2.1) * 0.15)


func eyes() -> Vector3:
	return pawn.position + Vector3(0, 1.3, 0)
