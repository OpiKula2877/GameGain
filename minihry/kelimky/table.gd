class_name KelimkyTable
extends Node3D
## Kelímky na stole a kulička pod jedním z nich. Polohy se počítají rovnou z pohledu, takže scéna
## postavená uprostřed míchání ukáže totéž co ta, která běží od začátku.

const TOP := 1.0
const FRONT := 0.35
const SIZE := 0.98
## Průměr kelímku ve scéně.
const WIDE := 0.87 * SIZE
const GAP := {3: 1.6, 4: 1.34}
## Jak daleko před řadu a za řadu se při prohození zajíždí.
const ROUND_TRIP := 1.08
const LIFT := 0.95
const BALL := 0.24
## Průběh ukázky: spustit kelímky z minula, zvednout ten správný a zase přikrýt.
const SETTLE := 0.3
const COVER := 0.45
## Průběh odhalení: nejdřív dopadnou ruce, pak se zvedne kelímek.
const OPEN_AFTER := 0.6

var _cups: Array[Node3D] = []
var _heights: Array[float] = []
var _ball: MeshInstance3D
var _round := -1
var _lifted := -1


func _init() -> void:
	for i in 4:
		var cup := Look.add(self, "kelimky_kelimek", Vector3.ZERO, 0.0, SIZE)
		cup.visible = false
		_cups.append(cup)
		_heights.append(0.0)
	_ball = Shapes.add(self, Shapes.ball(BALL), Color("20c8b4"), Vector3.ZERO, Vector3.ZERO, 0.35)
	(_ball.material_override as StandardMaterial3D).roughness = 0.25
	_ball.visible = false


static func slot(i: int, count: int) -> Vector3:
	return Vector3((i - (count - 1) / 2.0) * GAP[count], TOP, FRONT)


## Místo kelímku při prohazování: polovina elipsy, jeden jde před řadou a druhý za ní.
static func crossing(from: Vector3, to: Vector3, t: float) -> Vector3:
	var angle := PI * smoothstep(0.0, 1.0, t)
	var at := from.lerp(to, (1.0 - cos(angle)) / 2.0)
	at.z += ROUND_TRIP * sin(angle) * signf(to.x - from.x)
	return at


## Polohy kelímků na stole podle jejich čísla.
func places() -> Array:
	return _cups.filter(func(c: Node3D) -> bool: return c.visible).map(
			func(c: Node3D) -> Vector3: return Vector3(c.position.x, TOP, c.position.z))


func ball_visible() -> bool:
	return _ball.visible


## Které místo je zvednuté, -1 žádné.
func lifted() -> int:
	return _lifted


func show_view(view: Dictionary, delta: float) -> void:
	var first := _round < 0
	if view.round != _round:
		if not first:
			_sort_cups()
		_round = view.round
	var count: int = view.count
	_lifted = _raised_place(view)
	for c in _cups.size():
		var cup := _cups[c]
		cup.visible = c < count
		if c >= count:
			continue
		var place: int = view.order.find(c)
		cup.position = slot(place, count)
		if view.has("swap"):
			if place == view.swap.a:
				cup.position = crossing(slot(view.swap.a, count), slot(view.swap.b, count), view.swap.t)
			elif place == view.swap.b:
				cup.position = crossing(slot(view.swap.b, count), slot(view.swap.a, count), view.swap.t)
		var up := 1.0 if place == _lifted else 0.0
		_heights[c] = up if first else Smooth.num(_heights[c], up, 13.0, delta)
		if up == 0.0 and _heights[c] < 0.004:
			_heights[c] = 0.0
		cup.position.y = TOP + LIFT * _heights[c]
		cup.rotation.x = -0.5 * _heights[c]
	_show_ball(view)


## Kelímky jsou k nerozeznání, takže se mezi koly přečíslují podle místa, na kterém stojí.
func _sort_cups() -> void:
	var pairs := []
	for i in _cups.size():
		pairs.append([_cups[i].position.x if _cups[i].visible else INF, i])
	pairs.sort()
	var cups: Array[Node3D] = []
	var heights: Array[float] = []
	for pair: Array in pairs:
		cups.append(_cups[pair[1]])
		heights.append(_heights[pair[1]])
	_cups = cups
	_heights = heights


func _raised_place(view: Dictionary) -> int:
	var since: float = view.total - view.left
	match view.phase:
		"ukaz":
			return view.order.find(view.ball) if since >= SETTLE and view.left > COVER else -1
		"odhaleni":
			return view.right if since >= OPEN_AFTER else -1
		"konec":
			return view.right
	return -1


func _show_ball(view: Dictionary) -> void:
	_ball.visible = false
	if not view.has("ball"):
		return
	var cup := _cups[view.ball]
	if _heights[view.ball] > 0.02 and (view.phase != "ukaz" or view.total - view.left >= SETTLE):
		_ball.visible = true
		_ball.position = Vector3(cup.position.x, TOP + BALL, cup.position.z)
