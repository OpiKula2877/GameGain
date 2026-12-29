class_name ZabradliBalancer
extends Node3D
## Hráč na trubce: kácí se kolem chodidel, vyvažuje tyčí a když spadne, letí obloukem na svou hromadu matrací.
## Počátek je na trubce, x = 0 pod chodidly.

const LEAN := 0.95
const FLY := 0.85
const POLE_AT := Vector3(0, 0.74, 0.52)

signal landed

var pawn: Pawn
## Kde na matracích hráč skončí, vůči trubce.
var bed := Vector3(0, -1.8, 2.3)

var _stand := Node3D.new()
var _pole: Node3D
var _way := 1.0
## Vteřiny od pádu, −1 dokud stojí.
var _flying := -1.0
var _pole_lean := 0.0


func _init(figure: Pawn) -> void:
	add_child(_stand)
	pawn = figure
	figure.reparent(_stand, false)
	# Figurka má tělo kousek nad zemí kvůli prstenci, na trubce by se vznášela.
	figure.position = Vector3(0, -0.1, 0)
	figure.ring.visible = false
	_pole = Look.add(_stand, "zabradli_tyc", POLE_AT)


func paint(color: Color) -> void:
	Look.paint(_pole, color)


## Náklon v radiánech, doprava kladný.
func lean_angle() -> float:
	return -_stand.rotation.z


func is_down() -> bool:
	return _flying >= 0.0


## Náklon podle pravidel, −1 až 1. at_once pro scénu postavenou uprostřed hry.
func lean(angle: float, swing: float, delta: float, at_once := false) -> void:
	if is_down():
		return
	var goal := -angle * LEAN
	_stand.rotation.z = goal if at_once else Smooth.num(_stand.rotation.z, goal, 24.0, delta)
	_pole_lean = Smooth.num(_pole_lean, clampf(angle * 0.7 + swing * 0.25, -0.75, 0.75), 9.0, delta)
	_pole.rotation.z = _pole_lean
	pawn.reach("vpred", 0.2)


func tumble(way: float) -> void:
	_way = way
	_flying = 0.0
	pawn.reach("nahoru", 0.12)
	# Tyč padá sama, bez hráče.
	_pole.reparent(self)
	var t := _pole.create_tween().set_parallel()
	t.tween_property(_pole, "position", Vector3(-way * 0.5, -2.95, 0.75), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_pole, "rotation", Vector3(0, way * 0.35, way * TAU), 0.8)


## Rovnou leží dole, scéna začala až po pádu.
func lie(way: float) -> void:
	_way = way
	_flying = FLY
	_pole.reparent(self)
	_pole.position = Vector3(-way * 0.5, -2.95, 0.75)
	_pole.rotation = Vector3(0, way * 0.35, 0)
	_stand.position = bed
	_stand.rotation.z = 0.0
	pawn.fall()


## Vítěz, ať už stojí na trubce, nebo dopadl jako druhý.
func get_up() -> void:
	if is_down():
		pawn.rise()
		return
	_pole.visible = false
	create_tween().tween_property(_stand, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _flying < 0.0 or _flying >= FLY:
		return
	_flying = minf(_flying + delta, FLY)
	var t := _flying / FLY
	_stand.position = Vector3(bed.x * t, bed.y * t * t + sin(t * PI) * 0.55, bed.z * smoothstep(0.0, 0.8, t))
	_stand.rotation.z = lerpf(-_way * LEAN, -_way * TAU, t)
	if t >= 1.0:
		_stand.rotation.z = 0.0
		pawn.fall()
		pawn.squash(0.9)
		landed.emit()
