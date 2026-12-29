class_name PinecPlayer
extends Node3D
## Hráč s pálkou. Uzel stojí tam, kde je v pravidlech pálka, figurka je kousek za ní.

const SIZE := 1.5
const PADDLE := 1.25
## Kde je střed figurky vůči pálce: za čárou a dál od kamery, aby pálka nezakryla obličej.
const BODY := Vector3(0.62, 0, -0.62)
## Střed čepele je v modelu tak vysoko nad dlaní.
const BLADE := 0.52 * PADDLE
const HEIGHT := 1.18

var pawn: Pawn
var _side: float
var _paddle: Node3D
var _swing := 0.0
var _lean := 0.0


func _init(player: int, figure: Pawn) -> void:
	_side = -1.0 if player == 0 else 1.0
	pawn = figure
	pawn.position = Vector3(_side * BODY.x, 0, BODY.z)
	pawn.rotation.y = -_side * 1.05
	add_child(pawn)
	_paddle = Node3D.new()
	add_child(_paddle)
	Look.paint(Look.add(_paddle, "pinec_palka", Vector3.ZERO, 0.0, PADDLE), Ui.PLAYER[player])
	_pose()


func hit(power: float) -> void:
	_swing = 1.0
	_lean = clampf(power, -1.0, 1.0)
	pawn.squash(0.22)


func move(y: float, delta: float) -> void:
	var before := position.z
	position.z = y
	pawn.stride(absf(position.z - before) / maxf(delta, 0.001) * 0.6, delta)
	_swing = maxf(0.0, _swing - delta * 4.0)
	_pose()


## Držadlo míří k figurce, čepel ke kameře a kouká k síti a trochu vzhůru, takže je vidět celá.
## Při úderu vyjede dopředu a stočí se po směru švihu.
func _pose() -> void:
	var push := sin(_swing * PI)
	var along := Vector3(-_side * 0.35, 0.25 + 0.3 * push, 0.9).normalized()
	var face := Vector3(-_side * (0.75 + 0.5 * push), 0.72 - 0.4 * push, 0.5 - 0.6 * _lean * push)
	var across := along.cross(face).normalized()
	# Čepel kouká proti ose Y modelu, tedy v Godotu po ose z.
	_paddle.basis = Basis(across, along, across.cross(along))
	var middle := Vector3(-_side * (0.05 + 0.5 * push), HEIGHT + 0.12 * push, 0.0)
	_paddle.position = middle - along * BLADE


## Na vyhlášení pálka visí v ruce.
func rest(on: bool) -> void:
	_paddle.visible = not on
