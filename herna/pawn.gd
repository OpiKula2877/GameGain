class_name Pawn
extends Node3D
## Figurka složená z jednoduchých těles, výška kolem 1,2.

var _body: Node3D


func _init(id: String, player: int) -> void:
	var ring := Shapes.cone(0.42, 0.42, 0.07)
	Shapes.add(self, ring, Ui.PLAYER[player], Vector3(0, 0.05, 0), Vector3.ZERO, 0.6)
	_body = Node3D.new()
	_body.position.y = 0.08
	add_child(_body)
	match id:
		"bob":
			Shapes.add(_body, Shapes.cone(0.16, 0.27, 1.0), Color("f2efe4"), Vector3(0, 0.5, 0))
			Shapes.add(_body, Shapes.cone(0.17, 0.17, 0.22), Color("c9a063"), Vector3(0, 0.12, 0))
			Shapes.add(_body, Shapes.ball(0.26, 0.6), Ui.EMBER, Vector3(0, 1.02, 0), Vector3.ZERO, 2.5)
			_eyes(Vector3(0, 0.72, 0.21), 0.08)
		"babka":
			Shapes.add(_body, Shapes.cone(0.36, 0.16, 0.75), Color("a35bb5"), Vector3(0, 0.37, 0))
			Shapes.add(_body, Shapes.ball(0.23), Color("f0c9a4"), Vector3(0, 0.88, 0))
			Shapes.add(_body, Shapes.ball(0.24, 0.75), Color("d9d9e3"), Vector3(0, 0.97, -0.06))
			Shapes.add(_body, Shapes.ball(0.11), Color("d9d9e3"), Vector3(0, 1.17, -0.08))
			_eyes(Vector3(0, 0.88, 0.2), 0.08)
			Shapes.add(_body, Shapes.cone(0.1, 0.06, 0.36), Color("58d3c0"), Vector3(0.34, 0.45, 0.16),
					Vector3.ZERO, 0.5)
		"kapr":
			Shapes.add(_body, Shapes.ball(0.33, 1.5), Color("5fa8a0"), Vector3(0, 0.62, 0))
			Shapes.add(_body, Shapes.ball(0.24, 1.5), Color("e8d9a6"), Vector3(0, 0.58, 0.13))
			for s in [-1, 1]:
				Shapes.add(_body, Shapes.cone(0.16, 0.02, 0.34), Color("3d7f7a"),
						Vector3(0.18 * s, 0.1, 0), Vector3(0, 0, 0.7 * s))
				Shapes.add(_body, Shapes.cone(0.12, 0.01, 0.3), Color("3d7f7a"),
						Vector3(0.38 * s, 0.62, 0), Vector3(0, 0, -1.2 * s))
			_eyes(Vector3(0, 0.86, 0.23), 0.12)
			Shapes.add(_body, Shapes.ball(0.08, 0.6), Color("d98b7a"), Vector3(0, 0.7, 0.35))
		"pepa":
			Shapes.add(_body, Shapes.cone(0.3, 0.24, 0.68), Color("35519f"), Vector3(0, 0.34, 0))
			Shapes.add(_body, Shapes.cone(0.31, 0.31, 0.08), Color("1c2340"), Vector3(0, 0.24, 0))
			Shapes.add(_body, Shapes.ball(0.23), Color("f0c9a4"), Vector3(0, 0.84, 0))
			Shapes.add(_body, Shapes.cone(0.25, 0.32, 0.16), Color("23366f"), Vector3(0, 1.06, 0))
			Shapes.add(_body, Shapes.box(Vector3(0.32, 0.03, 0.18)), Color("111629"), Vector3(0, 0.98, 0.24))
			Shapes.add(_body, Shapes.ball(0.05), Ui.GOLD, Vector3(0, 1.06, 0.3), Vector3.ZERO, 1.0)
			Shapes.add(_body, Shapes.box(Vector3(0.2, 0.05, 0.05)), Color("5b3a22"), Vector3(0, 0.76, 0.23))
			_eyes(Vector3(0, 0.88, 0.2), 0.08)
		"zdenda":
			Shapes.add(_body, Shapes.cone(0.32, 0.26, 0.5), Color("3f7fbf"), Vector3(0, 0.25, 0))
			Shapes.add(_body, Shapes.ball(0.24), Color("f0c9a4"), Vector3(0, 0.62, 0))
			Shapes.add(_body, Shapes.ball(0.24, 1.2), Color("f4f1ea"), Vector3(0, 0.48, 0.11))
			Shapes.add(_body, Shapes.cone(0.28, 0.01, 0.62), Color("d94a3d"), Vector3(0, 1.03, -0.02),
					Vector3(-0.12, 0, 0))
			Shapes.add(_body, Shapes.ball(0.06), Color("e88f7a"), Vector3(0, 0.62, 0.26))
			_eyes(Vector3(0, 0.7, 0.21), 0.09)
		_:
			Shapes.add(_body, Shapes.ball(0.34, 1.15), Color("a8855a"), Vector3(0, 0.4, 0))
			Shapes.add(_body, Shapes.ball(0.27, 0.9), Color("a8855a"), Vector3(0, 0.88, 0.04))
			Shapes.add(_body, Shapes.ball(0.21, 0.8), Color("e8d3ac"), Vector3(0, 0.87, 0.13))
			for s in [-1, 1]:
				Shapes.add(_body, Shapes.cone(0.08, 0.06, 0.62), Color("8d6d47"),
						Vector3(0.36 * s, 0.34, 0.08), Vector3(0, 0, 0.35 * s))
			_eyes(Vector3(0, 0.92, 0.28), 0.1)


## Oči jsou samozřejmě červené.
func _eyes(center: Vector3, gap: float) -> void:
	for s in [-1, 1]:
		Shapes.add(_body, Shapes.ball(0.065), Color("ffd9d2"), center + Vector3(gap * s, 0, 0))
		Shapes.add(_body, Shapes.ball(0.034), Color("8c1f1f"), center + Vector3(gap * s, 0, 0.045))


func hop() -> void:
	var t := create_tween()
	t.tween_property(_body, "position:y", 0.6, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(_body, "position:y", 0.08, 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


func celebrate() -> void:
	var t := create_tween().set_loops(3)
	t.tween_property(_body, "position:y", 0.9, 0.2).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_body, "rotation:y", TAU, 0.4).from(0.0)
	t.tween_property(_body, "position:y", 0.08, 0.2).set_trans(Tween.TRANS_SINE)
