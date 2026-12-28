class_name RizkyTower
extends Node3D
## Věž z řízků na talíři. Co bod, to řízek, takže je na první pohled vidět, kdo vede.

const MOST := 70
const STEP := 0.1
const TALLEST := 2.6
const SIZE := 1.12
const LOW := 0.07

var _layers: Array[Node3D] = []
var _count := 0
var _height := 0.0
var _step := STEP
var _time := 0.0
var _shiver := 0.0


func _init(player: int) -> void:
	Look.add(self, "rizky_talir")
	Shapes.add(self, _ring(), Ui.PLAYER[player], Vector3(0, 0.03, 0), Vector3.ZERO, 0.6)
	_time = player * 2.0


static func _ring() -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.84
	return torus


func count() -> int:
	return _count


## Vršek věže, kam padají rozkrojené kusy.
func top() -> Vector3:
	return position + Vector3(0, LOW + _step * _count + 0.1, 0)


## highest je větší z obou skóre, aby měly obě věže stejné měřítko.
func set_count(points: int, highest: int, at_once: bool) -> void:
	_step = minf(STEP, TALLEST / maxi(1, highest))
	if points < _count:
		_shiver = 1.0
	_count = mini(points, MOST)
	while _layers.size() < _count:
		var i := _layers.size()
		var layer := Look.add(self, "rizky_vrstva", Vector3(0, LOW + _step * i + (0.0 if at_once else 0.7), 0), i * 2.4, SIZE)
		# Tolik řízků by stínilo samo sobě, stačí každý třetí.
		if i % 3:
			Look.shadowless(layer)
		_layers.append(layer)
	while _layers.size() > _count:
		_layers.pop_back().queue_free()
	if at_once:
		_settle(1.0)


func _process(delta: float) -> void:
	_time += delta
	_shiver = maxf(0.0, _shiver - delta * 1.3)
	_settle(1.0 - exp(-delta * 13.0))


## Čím vyšší věž, tím víc se kymácí.
func _settle(share: float) -> void:
	for i in _layers.size():
		var high := _step * i
		var bend := (sin(_time * 1.4 + high * 0.5) * 0.03 + sin(_time * 31.0) * 0.05 * _shiver) * high * high * 0.35
		var goal := Vector3(sin(i * 4.1) * 0.05 + bend, LOW + high, cos(i * 2.9) * 0.05)
		_layers[i].position = _layers[i].position.lerp(goal, share)
