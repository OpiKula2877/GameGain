class_name CubeDie
extends Node3D
## Obyčejná kostka 1 až 6. Platí číslo nahoře.

signal landed

## Polovina hrany.
const HALF := 0.655
const NORMALS: Array[Vector3] = [Vector3.BACK, Vector3.UP, Vector3.RIGHT, Vector3.LEFT,
		Vector3.DOWN, Vector3.FORWARD]
const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)],
	5: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(0, 0)],
	6: [Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)],
}


static func basis_for(value: int) -> Basis:
	var n := NORMALS[value - 1]
	if n == Vector3.UP:
		return Basis.IDENTITY
	if n == Vector3.DOWN:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(n, Vector3.UP))


func _init() -> void:
	add_child(Look.model("kostka"))
	var dot := CylinderMesh.new()
	dot.top_radius = 0.13
	dot.bottom_radius = 0.13
	dot.height = 0.03
	for value: int in PIPS:
		var n := NORMALS[value - 1]
		var side := Vector3.UP if absf(n.y) < 0.5 else Vector3.RIGHT
		var other := n.cross(side)
		for p: Vector2 in PIPS[value]:
			var pos := n * 0.655 + side * p.x * 0.36 + other * p.y * 0.36
			_add(dot, Transform3D(Basis(Quaternion(Vector3.UP, n)) if n != Vector3.DOWN
					else Basis(Vector3.RIGHT, PI), pos), Ui.NIGHT)


func _add(mesh: Mesh, where: Transform3D, color: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.transform = where
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.4
	m.material_override = mat
	add_child(m)


func roll_to(value: int) -> void:
	var goal := Quaternion(Vector3.UP, -0.3) * Quaternion(basis_for(value))
	var tween := create_tween()
	tween.tween_method(_tumble.bind(goal), 0.0, 1.0, 1.1)
	tween.finished.connect(func(): landed.emit())


func _tumble(t: float, goal: Quaternion) -> void:
	var left := pow(1.0 - t, 2.0)
	quaternion = Quaternion(Vector3(0.7, 0.5, 0.4).normalized(), left * 18.0) * goal
	# Nejnižší roh leží vždycky na podložce nebo nad ní.
	var reach := HALF * (absf(basis.x.y) + absf(basis.y.y) + absf(basis.z.y))
	position = Vector3(-left * 3.0, reach + floor_y() + absf(sin(t * PI * 2.0)) * (1.0 - t) * 1.6, 0)


func highlight(_value: int) -> void:
	pass


func floor_y() -> float:
	return -HALF


func corners() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 8:
		out.append(Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * HALF)
	return out
