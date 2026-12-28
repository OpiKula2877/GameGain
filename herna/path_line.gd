class_name PathLine
extends RefCounted
## Prostorová čára s měřenou délkou. Skládá se z rovných kusů a oblouků, políčka na ní leží stejně daleko od sebe.

const STEP := 0.05

var _line := PackedVector3Array()
var _lengths := PackedFloat32Array([0.0])


func _init(start: Vector3) -> void:
	_line.append(start)


func total() -> float:
	return _lengths[-1]


func end() -> Vector3:
	return _line[-1]


## Bod ve vzdálenosti s od začátku.
func at(s: float) -> Vector3:
	var i := clampi(_lengths.bsearch(s), 1, _line.size() - 1)
	return _line[i - 1].lerp(_line[i], clampf((s - _lengths[i - 1]) / (_lengths[i] - _lengths[i - 1]), 0.0, 1.0))


## Vodorovný směr chůze.
func heading(s: float) -> Vector3:
	var d := at(minf(s + 0.1, total())) - at(maxf(s - 0.1, 0.0))
	return Vector3(d.x, 0, d.z).normalized()


func straight(to: Vector3) -> void:
	var from := end()
	var steps := ceili(from.distance_to(to) / STEP)
	for i in range(1, steps + 1):
		_add(from.lerp(to, i / float(steps)))


## Vodorovný oblouk kolem středu (x, z) mezi úhly a0 a a1.
func arc(center: Vector2, r: float, a0: float, a1: float) -> void:
	var y := end().y
	for i in range(1, 81):
		var a := lerpf(a0, a1, i / 80.0)
		_add(Vector3(center.x + cos(a) * r, y, center.y + sin(a) * r))


func _add(p: Vector3) -> void:
	var d := _line[-1].distance_to(p)
	if d > 0.0001:
		_lengths.append(_lengths[-1] + d)
		_line.append(p)
