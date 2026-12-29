class_name BabkaOknoSneaker
extends Node3D
## Plížící se figurka s přenosným keřem. Za pochodu ho nese před sebou, v klidu si za něj dřepne
## a dělá zeleň. Keř stojí mezi ní a oknem, takže hráči na figurku vidí a babka ne.

const SIZE := 1.6
const CROUCH := 0.8

var pawn: Pawn
var part := 0.0

var _lane: int
var _bush: Node3D
var _goal := 0.0
var _moving := false
var _running_back := false
var _away := false
## O kolik na konci ustoupí, aby nestál druhému před nosem.
var _aside := 0.0
var _stepped := 0.0


func _init(player: int, figure: Pawn) -> void:
	_lane = player
	pawn = figure
	add_child(pawn)
	_bush = Look.add(self, "babka_okno_ker", Vector3.ZERO, 0.0, 1.1)


## at_once je první pohled: figurka je rovnou tam, kde má být.
func follow(new_goal: float, moving: bool, caught: bool, at_once: bool) -> void:
	_goal = new_goal
	_moving = moving
	if caught:
		_running_back = true
	if at_once:
		part = _goal
		_running_back = false
		_hide(1.0)


## Konec: keř stranou a postavit se.
func stand(aside: float, at_once := false) -> void:
	_away = true
	_aside = aside
	if at_once:
		_hide(1.0)


func _process(delta: float) -> void:
	var before := part
	part = Smooth.num(part, _goal, 5.0 if _running_back else 16.0, delta)
	if _running_back and absf(part - _goal) < 0.01:
		_running_back = false
	var speed := absf(part - before) * (BabkaOknoYard.DOOR.x - BabkaOknoYard.FROM) / maxf(delta, 0.001)
	pawn.stride(speed * 2.2 if not _away else 0.0, delta)
	_hide(1.0 - exp(-delta * 13.0))


func _hide(k: float) -> void:
	_stepped = lerpf(_stepped, _aside, k)
	position = BabkaOknoYard.way(_lane, part) + Vector3(_stepped, 0, 0)
	var busy := (_moving or _running_back) and not _away
	var turn := 0.15
	var spot := Vector3(0.05, 0.0, -0.72)
	var tall := SIZE * CROUCH
	if _away:
		turn = 0.0
		spot = Vector3(-1.15 if _lane == 0 else 1.15, 0.0, -0.3)
		tall = SIZE
	elif _running_back:
		turn = -PI / 2.0
		spot = Vector3(-0.7, 0.55, 0.1)
		tall = SIZE
	elif busy:
		turn = 1.25
		spot = Vector3(0.74, 0.18 + 0.05 * absf(sin(part * 90.0)), 0.12)
		tall = SIZE * 0.95
	pawn.rotation.y = lerp_angle(pawn.rotation.y, turn, k)
	pawn.scale = pawn.scale.lerp(Vector3.ONE * tall, k)
	_bush.position = _bush.position.lerp(spot, k)
	_bush.rotation.z = lerpf(_bush.rotation.z, 0.12 * sin(part * 110.0) if busy else 0.0, k)
	if not _away:
		pawn.reach("nahoru" if _running_back else ("vpred" if busy else "klid"))
