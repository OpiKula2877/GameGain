class_name TetraDie
extends Node3D
## Huliva: pravidelný čtyřstěn, platí číslo u horního vrcholu.

signal landed

const VERTICES: Array[Vector3] = [
	Vector3(0.0, 1.0, 0.0),
	Vector3(0.942809, -0.333333, 0.0),
	Vector3(-0.471405, -0.333333, 0.816497),
	Vector3(-0.471405, -0.333333, -0.816497),
]


static func basis_for(value: int) -> Basis:
	var up := Basis(Quaternion(VERTICES[value - 1], Vector3.UP))
	# Otočí jednu stěnu čelem ke kameře, tedy spodní vrchol dozadu.
	var back: Vector3 = up * VERTICES[value % 4]
	return Basis(Vector3.UP, atan2(back.x, back.z) * -1.0 + PI) * up


func _init() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for skip in 4:
		var face: Array[int] = []
		for i in 4:
			if i != skip:
				face.append(i)
		var center := (VERTICES[face[0]] + VERTICES[face[1]] + VERTICES[face[2]]) / 3.0
		var normal := center.normalized()
		var a := VERTICES[face[0]]
		var b := VERTICES[face[1]]
		var c := VERTICES[face[2]]
		if (b - a).cross(c - a).dot(normal) > 0.0:
			var swap := b
			b = c
			c = swap
		for v in [a, b, c]:
			st.set_normal(normal)
			st.add_vertex(v)
		for i in face:
			_add_number(i + 1, center, normal)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Ui.LEAF
	mat.roughness = 0.35
	mat.rim_enabled = true
	mesh.material_override = mat
	add_child(mesh)


func _add_number(number: int, center: Vector3, normal: Vector3) -> void:
	var to := (VERTICES[number - 1] - center).normalized()
	var l := Label3D.new()
	l.text = str(number)
	l.font_size = 96
	l.pixel_size = 0.0036
	l.modulate = Ui.NIGHT
	l.outline_size = 0
	l.basis = Basis(to.cross(normal), to, normal)
	l.position = center + to * 0.52 + normal * 0.01
	add_child(l)


## Zakutálí se a skončí přesně na daném čísle.
func roll_to(value: int) -> void:
	var goal := Quaternion(basis_for(value))
	var tween := create_tween()
	tween.tween_method(_tumble.bind(goal), 0.0, 1.0, 1.7)
	tween.tween_property(self, "scale", Vector3.ONE * 1.18, 0.12)
	tween.tween_property(self, "scale", Vector3.ONE, 0.18)
	tween.finished.connect(func(): landed.emit())


func _tumble(t: float, goal: Quaternion) -> void:
	var left := pow(1.0 - t, 2.0)
	quaternion = Quaternion(Vector3(1, 0.3, 0.6).normalized(), left * 22.0) * goal
	position = Vector3(left * 3.0, absf(sin(t * PI * 3.0)) * (1.0 - t) * 1.8, 0)
