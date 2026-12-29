class_name BusSign
extends Node3D
## Svítící tabule nad řidičem: šipka zatáčky, stopka, nebo dvě šipky nahoru, když na to šlápne.

const COLORS := {"vlevo": Color("ffb020"), "vpravo": Color("ffb020"), "brzda": Color("ff3040"), "plyn": Color("4fe06a")}

var _signs := {}
var _bar: MeshInstance3D
var _age := 0.0


func _init() -> void:
	for kind: String in COLORS:
		var sign := Node3D.new()
		add_child(sign)
		_signs[kind] = sign
	for k in [-1, 1]:
		var arrow: Node3D = _signs["vlevo" if k < 0 else "vpravo"]
		for i in 3:
			_chevron(arrow, Vector3(k * (-0.85 + 0.75 * i), 0, 0), k * -PI / 2.0, "vlevo")
	for i in 3:
		_chevron(_signs.plyn, Vector3((i - 1) * 0.95, 0, 0), 0.0, "plyn")
	var stop := CylinderMesh.new()
	stop.top_radius = 0.36
	stop.bottom_radius = 0.36
	stop.height = 0.04
	stop.radial_segments = 8
	for i in 3:
		var at := Vector3((i - 1) * 0.95, 0, 0)
		Shapes.add(_signs.brzda, stop, COLORS.brzda, at, Vector3.ZERO, 1.7).basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI / 8.0)
		Shapes.add(_signs.brzda, Shapes.box(Vector3(0.44, 0.13, 0.04)), Color.WHITE, at + Vector3(0, 0, 0.03), Vector3.ZERO, 1.0)
	_bar = Shapes.add(self, Shapes.box(Vector3(3.2, 0.06, 0.03)), Color.WHITE, Vector3(0, -0.4, 0.02), Vector3.ZERO, 1.5)
	show_sign("", 0.0)


## Šipka ze dvou trámků, angle 0 míří nahoru.
func _chevron(parent: Node3D, at: Vector3, angle: float, kind: String) -> void:
	var one := Node3D.new()
	one.position = at
	one.rotation.z = angle
	parent.add_child(one)
	for k in [-1, 1]:
		Shapes.add(one, Shapes.box(Vector3(0.15, 0.52, 0.04)), COLORS[kind], Vector3(k * 0.16, 0, 0), Vector3(0, 0, k * PI / 4.0), 1.7)


## left = kolik času do hodu zbývá, 1 až 0. Proužek pod značkou se krátí.
func show_sign(kind: String, left: float) -> void:
	for k: String in _signs:
		_signs[k].visible = k == kind
	_bar.visible = kind != "" and left > 0.0
	_bar.scale.x = maxf(0.01, left)


func _process(delta: float) -> void:
	_age += delta
	for k: String in _signs:
		_signs[k].scale = Vector3.ONE * (1.0 + 0.06 * sin(_age * 16.0))
