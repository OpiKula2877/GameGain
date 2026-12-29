class_name RollJury
extends Node3D
## Porota za stolem. Každý porotce zvedne dvě plácačky, pro každého hráče jednu.

const PLACES := [-1.9, 0.0, 1.9]

var _paddles: Array[Array] = []
var _raised := [0.0, 0.0, 0.0]
var _goal := 0
var _first := true


func _init() -> void:
	Look.add(self, "motani_porota", Vector3.ZERO, 0.0, 1.0)
	for i in 3:
		var pair := []
		for p in 2:
			var paddle := Look.add(self, "motani_cedulka", Vector3.ZERO, 0.0, 0.86)
			Look.paint(paddle, Ui.PLAYER[p])
			var l := Label3D.new()
			l.font = load("res://ui/pisma/Bungee-Regular.ttf")
			l.font_size = 128
			l.pixel_size = 0.0036
			l.modulate = Ui.NIGHT
			l.outline_size = 0
			l.position = Vector3(0, 0.95, 0.075)
			paddle.add_child(l)
			pair.append([paddle, l])
		_paddles.append(pair)


## points = ukázané známky obou hráčů.
func show_points(points: Array) -> void:
	_goal = points[0].size()
	for i in _goal:
		for p in 2:
			_paddles[i][p][1].text = str(points[p][i])
	if _first:
		_first = false
		for i in 3:
			_raised[i] = 1.0 if i < _goal else 0.0


func _process(delta: float) -> void:
	for i in 3:
		_raised[i] = Smooth.num(_raised[i], 1.0 if i < _goal else 0.0, 9.0, delta)
		for p in 2:
			var side := -1.0 if p == 0 else 1.0
			var paddle: Node3D = _paddles[i][p][0]
			paddle.visible = _raised[i] > 0.02
			paddle.position = Vector3(PLACES[i] + side * 0.45, lerpf(-0.6, 1.0, _raised[i]), 0.42)
			paddle.rotation.z = -side * 0.14 * _raised[i]
