class_name VozikyCart
extends Node3D
## Vozík s posádkou. V koši leží přesně tolik mincí, kolik má hráč bodů.

const RIDER := 1.3
## Kde figurka stojí při jízdě a kde při vyhlášení, vedle koše.
const BEHIND := Vector3(0, 0, -0.86)
const BESIDE := Vector3(1.25, 0, 0.35)
## Střed mince nad jejím počátkem.
const COIN_MIDDLE := Vector3(0, 0.24, 0)
const FULL := 42

var pawn: Pawn
## Vyhlášení: figurka stojí vedle vozíku, −1 vlevo, 1 vpravo. Nula znamená, že se jede.
var beside := 0.0

var _model: Node3D
var _heap: Array[Node3D] = []
var _smoke: GPUParticles3D
var _tilt := 0.0
var _nose := 0.0


func _init(player: int, figure: Pawn) -> void:
	pawn = figure
	pawn.position = BEHIND
	pawn.ring.visible = false
	add_child(pawn)
	_model = Look.add(self, "voziky_vozik", Vector3.ZERO, 0.0, 1.12)
	Look.paint(_model, Ui.PLAYER[player], 0.18)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.98
	torus.outer_radius = 1.1
	var ring := Shapes.add(self, torus, Ui.PLAYER[player], Vector3(0, 0.03, -0.05), Vector3.ZERO, 0.9)
	ring.scale.y = 0.3
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke = Look.smoke(0.42, 22, 0.55)
	_smoke.position = Vector3(0, 0.2, -1.1)
	_smoke.emitting = false
	add_child(_smoke)


func _ready() -> void:
	pawn.reach("vpred", 0.01)


func shown_coins() -> int:
	return _heap.size()


## Srovná hromádku v koši s počtem bodů.
func fill(count: int) -> void:
	count = mini(count, FULL)
	while _heap.size() > count:
		(_heap.pop_back() as Node3D).free()
	while _heap.size() < count:
		var i := _heap.size()
		var layer := i / 6
		var spread := 1.0 + 0.05 * layer
		var at := Vector3((i % 2 - 0.5) * 0.42 * spread, 0.47 + layer * 0.115, (i / 2 % 3 - 1) * 0.31 * spread + 0.28)
		at.x += sin(i * 2.4) * 0.03
		at.z += cos(i * 1.7) * 0.03
		var coin := Look.shadowless(Look.add(_model, "mince", at, i * 1.3, 1.1))
		coin.rotation.x = PI / 2.0 + sin(i * 3.1) * 0.28
		coin.position -= coin.basis * COIN_MIDDLE
		_heap.append(coin)


func bounce() -> void:
	_nose = 1.0
	pawn.squash(0.7)


func move(at: Vector3, heading: float, speed: Vector2, burst: bool, delta: float) -> void:
	position = at
	var turn := PI / 2.0 - heading
	var bend := angle_difference(rotation.y, turn)
	rotation.y = turn if absf(bend) > 2.5 else rotation.y + bend * (1.0 - exp(-delta * 22.0))
	var aside := speed.dot(Vector2.from_angle(heading + PI / 2.0))
	_tilt = Smooth.num(_tilt, clampf(aside * 0.07, -0.24, 0.24), 12.0, delta)
	_nose = maxf(0.0, _nose - delta * 2.6)
	_model.rotation = Vector3(sin(_nose * PI) * 0.3 * _nose, 0, _tilt)
	_smoke.emitting = burst
	pawn.position = Smooth.vec(pawn.position, BESIDE * Vector3(beside, 1, 1) if beside != 0.0 else BEHIND, 9.0, delta)
	pawn.stride(speed.length() * 0.8, delta)
