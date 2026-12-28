class_name PawnArms
extends RefCounted
## Ruce figurky. V modelu jsou obě v jednom kuse, tady se rozdělí na levou a pravou
## a pověsí na ramena, takže s nimi jde hýbat.

## Díly, které patří k rukám, a výška ramen.
const PARTS := {
	"pepa": [0.54, ["ruce", "manzety", "dlane"], ["obusek"]],
	"bob": [0.58, ["ruce", "manzety", "rukavice"], []],
	"babka": [0.55, ["ruce", "dlane"], ["bong", "voda", "kotlik"]],
	"kapr": [0.6, ["ploutve"], ["kachna", "zobak", "kocka"]],
	"zdenda": [0.48, ["ruce", "rukavice"], ["kvetinac", "hlina", "listy"]],
	"lubos": [0.6, ["ruce", "drapy"], ["polstar"]],
}
const SHOULDER := 0.19
## Kam míří ruka v jednotlivých pózách, z pohledu pravé strany.
const POSES := {"vpred": Vector3(0.1, 0.05, 1), "nahoru": Vector3(0.75, 1, 0.15), "stranou": Vector3(1, 0.15, 0.2), "dolu": Vector3(0.35, -1, 0.05)}

static var _halves := {}

var _arms: Array[Node3D] = []
var _rest: Array[Vector3] = []


func _init(model: Node3D, id: String) -> void:
	var spec: Array = PARTS[id]
	for s in 2:
		var arm := Node3D.new()
		arm.position = Vector3(SHOULDER * (1 if s == 1 else -1), spec[0], 0)
		model.add_child(arm)
		_arms.append(arm)
	var hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for name: String in spec[1]:
		var whole: MeshInstance3D = model.find_child(name, true, false)
		if not _halves.has(id + name):
			_halves[id + name] = _split(whole.mesh, whole.transform)
		var parts: Array = _halves[id + name]
		for s in 2:
			var half: MeshInstance3D = whole.duplicate()
			half.mesh = parts[s]
			_hang(half, s)
			# Poslední díl v seznamu je dlaň, nebo celá ruka.
			hand[s] = parts[3 + s]
		whole.mesh = parts[2]
		whole.visible = parts[2] != null
	for name: String in spec[2]:
		var thing: MeshInstance3D = model.find_child(name, true, false)
		thing.get_parent().remove_child(thing)
		_hang(thing, 1)
	for s in 2:
		_rest.append((hand[s] - _arms[s].position).normalized())


func _hang(part: MeshInstance3D, side: int) -> void:
	part.position -= _arms[side].position
	part.owner = null
	_arms[side].add_child(part)


## Trojúhelníky podle strany: [levá, pravá, zbytek na těle (drápy na nohou), střed levé, střed pravé].
static func _split(mesh: Mesh, place: Transform3D) -> Array:
	var data := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var sides: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for t in range(0, index.size(), 3):
		var p := place * points[index[t]]
		var s := 2 if p.y < 0.075 and absf(p.x) < 0.25 else (1 if p.x > 0.0 else 0)
		sides[s].append_array(index.slice(t, t + 3))
	var out: Array = sides.map(func(part: PackedInt32Array) -> Mesh:
		if part.is_empty():
			return null
		var arrays := data.duplicate()
		arrays[Mesh.ARRAY_INDEX] = part
		var half := ArrayMesh.new()
		half.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return half)
	for s in 2:
		var middle := Vector3.ZERO
		for i in sides[s]:
			middle += place * points[i] / sides[s].size()
		out.append(middle)
	return out


## Natočení ruky do pózy. side 0 je ruka vlevo z pohledu kamery, 1 vpravo.
func turn(side: int, pose: String) -> Quaternion:
	if not POSES.has(pose):
		return Quaternion.IDENTITY
	var way: Vector3 = POSES[pose]
	if side == 0:
		way.x = -way.x
	return Quaternion(_rest[side], way.normalized())


func arm(side: int) -> Node3D:
	return _arms[side]
