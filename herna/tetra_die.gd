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
	add_child(Look.model("ctyrsten"))
	for skip in 4:
		var face: Array[int] = []
		for i in 4:
			if i != skip:
				face.append(i)
		var center := (VERTICES[face[0]] + VERTICES[face[1]] + VERTICES[face[2]]) / 3.0
		var normal := center.normalized()
		for i in face:
			_add_number(i + 1, center, normal)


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
	var low := 0.0
	for v in VERTICES:
		low = minf(low, (basis * v).y)
	position = Vector3(left * 3.0, floor_y() - low + absf(sin(t * PI * 3.0)) * (1.0 - t) * 1.8, 0)


## Platné číslo u horního vrcholu zezlátne a ostatní vyblednou.
func highlight(value: int) -> void:
	for l: Label3D in find_children("*", "Label3D", true, false):
		var on := l.text == str(value)
		l.modulate = Ui.GOLD if on else Color(Ui.NIGHT, 0.25)
		l.outline_modulate = Ui.NIGHT
		l.outline_size = 26 if on else 0
		l.scale = Vector3.ONE * (1.35 if on else 0.8)


func floor_y() -> float:
	return VERTICES[1].y


func corners() -> Array[Vector3]:
	return VERTICES
