class_name Tubes
extends MultiMeshInstance3D
## Mnoho trubek a tyčí kreslených najednou: lešení, zábradlí, dráty.

var _places: Array[Transform3D] = []


func _init(material: Material) -> void:
	material_override = material


func add(a: Vector3, b: Vector3, r := 0.04) -> void:
	var along := b - a
	var up := along.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	_places.append(Transform3D(Basis(side * r, along, side.cross(up) * r), (a + b) / 2.0))


## Trubka po lomené čáře.
func line(points: PackedVector3Array, r := 0.04) -> void:
	for i in points.size() - 1:
		add(points[i], points[i + 1], r)


## Zavolat až po přidání všech trubek.
func finish() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = _places.size()
	for i in _places.size():
		multimesh.set_instance_transform(i, _places[i])


func places() -> Array[Transform3D]:
	return _places
