class_name CestaTrail
extends Node3D
## Svítící stopa na blátě. Roste s chůzí a společné úseky se nakonec rozzáří zlatě.

const WIDTH := 0.2
const GLOW_WIDTH := 0.62
const GOLD := Color("ffd23c")

var _points := PackedVector3Array()
var _common := PackedByteArray()
## Vzdálenost od začátku v každém bodě.
var _far := PackedFloat32Array()
var _line: MeshInstance3D
var _light: MeshInstance3D
var _shown := Vector2(-1, -1)


func _init(color: Color, height: float) -> void:
	position.y = height
	_light = _ribbon(GOLD, 0.75, 0.0)
	_line = _ribbon(color, 0.55, 0.012)


func _ribbon(color: Color, glow: float, height: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ArrayMesh.new()
	node.material_override = Shapes.material(color, glow)
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Trasa ve scéně a u každého úseku, jestli je společný. aside: o kolik se stopa kreslí vpravo.
func set_route(points: PackedVector3Array, common: PackedByteArray, aside := 0.0) -> void:
	_points = points
	var shifted := PackedVector3Array()
	for i in points.size():
		shifted.append(points[i] - _side(i) * aside)
	_points = shifted
	_common = common
	_far.clear()
	var sum := 0.0
	for i in points.size():
		sum += points[i].distance_to(points[i - 1]) if i > 0 else 0.0
		_far.append(sum)
	_shown = Vector2(-1, -1)


func length() -> float:
	return _far[-1] if not _far.is_empty() else 0.0


## Směr doprava od trasy v dané části, vyhlazený, aby figurka v zatáčce neuskočila.
func right(part: float) -> Vector3:
	var way := at(part + 0.04) - at(part - 0.04)
	return Vector3(-way.z, 0, way.x).normalized()


## Místo na trase, part je 0 až 1.
func at(part: float) -> Vector3:
	if _points.is_empty():
		return Vector3.ZERO
	var goal := clampf(part, 0.0, 1.0) * length()
	for i in range(1, _points.size()):
		if _far[i] >= goal:
			var step := _far[i] - _far[i - 1]
			return _points[i - 1].lerp(_points[i], (goal - _far[i - 1]) / step if step > 0.0 else 0.0)
	return _points[-1]


## V jaké části cesty se stopa poprvé dostane k místu. INF, když ho mine.
func part_near(place: Vector3, near: float) -> float:
	for i in _points.size():
		if _points[i].distance_to(place) < near:
			return _far[i] / maxf(length(), 0.001)
	return INF


## Ukáže stopu do dané části cesty a zlatou záři společných úseků do části lit.
func show_to(part: float, lit: float) -> void:
	if _shown == Vector2(part, lit):
		return
	_shown = Vector2(part, lit)
	_build(_line.mesh, WIDTH, part * length(), false)
	_build(_light.mesh, GLOW_WIDTH, lit * length(), true)


func lit_pieces() -> int:
	return _light.mesh.get_surface_count()


func _build(mesh: ArrayMesh, width: float, end: float, only_common: bool) -> void:
	mesh.clear_surfaces()
	var corners := PackedVector3Array()
	for i in range(1, _points.size()):
		if _far[i - 1] >= end:
			break
		if only_common and (i > _common.size() or not _common[i - 1]):
			continue
		var a := _points[i - 1]
		var b := _points[i]
		if _far[i] > end:
			b = a.lerp(b, (end - _far[i - 1]) / (_far[i] - _far[i - 1]))
		var side_a := _side(i - 1) * width / 2.0
		var side_b := _side(i) * width / 2.0
		corners.append_array([a - side_a, a + side_a, b + side_b, a - side_a, b + side_b, b - side_b])
	if corners.is_empty():
		return
	var normals := PackedVector3Array()
	normals.resize(corners.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Kolmo na trasu v bodě i, průměr obou sousedních úseků.
func _side(i: int) -> Vector3:
	var way := _points[mini(i + 1, _points.size() - 1)] - _points[maxi(i - 1, 0)]
	return Vector3(way.z, 0, -way.x).normalized()
