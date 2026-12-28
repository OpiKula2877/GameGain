class_name KoulovackaThrower
extends Node3D
## Hráč v kulichu a šále. Nad hlavou nosí zásobu koulí, při nápřahu drží kouli v ruce.

const Logic := preload("res://minihry/koulovacka/logic.gd")
const SIZE := 1.08

var pawn: Pawn

var _player: int
var _ammo: Array[Node3D] = []
var _in_hand: Node3D
var _hot := 0.0
var _age := 0.0
var _crouch := 0.0


func _init(player: int, figure: Pawn) -> void:
	_player = player
	pawn = figure
	add_child(pawn)
	for i in Logic.CARRY:
		_ammo.append(Look.add(self, "koulovacka_koule", Vector3.ZERO, i * 1.7, 1.15))
	_in_hand = Look.add(self, "koulovacka_koule", Vector3.ZERO, 0.0, 1.25)
	_in_hand.visible = false


func _ready() -> void:
	var hat := pawn.wear("koulovacka_kulich", 1.02)
	hat.position.y -= 0.03
	Look.paint(hat, Ui.PLAYER[_player])
	var scarf := Look.add(pawn, "koulovacka_sala", Vector3(0, 0.66, 0.0), 0.0, 1.0)
	pawn.hold(scarf)
	Look.paint(scarf, Ui.PLAYER[_player])


func threw() -> void:
	_hot = 0.22
	pawn.squash(0.3)


func move(at: Vector2, speed: float, facing: Vector2, charge: float, delta: float) -> void:
	_age += delta
	_hot = maxf(0.0, _hot - delta)
	pawn.position = Vector3(at.x, 0, at.y)
	pawn.face(facing, delta, 16.0)
	pawn.stride(speed * 0.9, delta)
	_in_hand.visible = charge >= 0.0
	if charge >= 0.0:
		# Čím větší nápřah, tím víc se koule v ruce klepe.
		var side := facing.orthogonal() * 0.4 - facing * (0.1 + 0.25 * charge)
		var shiver := sin(_age * 46.0) * 0.025 * charge
		_in_hand.position = Vector3(at.x + side.x + shiver, 1.35 + 0.15 * charge, at.y + side.y)


func pose(dazed: bool, gathering: float, charge: float, delta: float) -> void:
	_crouch = move_toward(_crouch, float(gathering > 0.0), delta * 7.0)
	var low := _crouch * (0.16 + 0.05 * sin(_age * 22.0))
	pawn.scale = Vector3(1.0 + low * 0.5, 1.0 - low, 1.0 + low * 0.5) * SIZE
	if dazed:
		pawn.reach("stranou", 0.08)
	elif charge >= 0.0:
		pawn.reach("nahoru", 0.12)
	elif _hot > 0.0:
		pawn.reach("vpred", 0.05)
	elif gathering > 0.0:
		pawn.reach("dolu", 0.1)
	else:
		pawn.reach("klid", 0.2)


## Zásoba nad hlavou. Prázdná se neukáže vůbec.
func carry(count: int) -> void:
	for i in _ammo.size():
		_ammo[i].visible = i < count
		var x := (i - (count - 1) / 2.0) * 0.44
		_ammo[i].position = pawn.position + Vector3(x, 2.3 + 0.04 * sin(_age * 3.0 + i), 0)
