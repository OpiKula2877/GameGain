class_name Pawn
extends Node3D
## Figurka z modelu v assets/modely, výška kolem 1,2.

var _body: Node3D


func _init(id: String, player: int) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.37
	ring.outer_radius = 0.47
	Shapes.add(self, ring, Ui.PLAYER[player], Vector3(0, 0.05, 0), Vector3.ZERO, 0.9)
	_body = Node3D.new()
	_body.position.y = 0.08
	add_child(_body)
	_body.add_child(Look.model(id))
	if id == "bob":
		var smoke := Look.smoke(0.2, 16, 2.6)
		smoke.position.y = 1.1
		_body.add_child(smoke)


func hop() -> void:
	var t := create_tween()
	t.tween_property(_body, "position:y", 0.6, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(_body, "position:y", 0.08, 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


func celebrate() -> void:
	var t := create_tween().set_loops(3)
	t.tween_property(_body, "position:y", 0.9, 0.2).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_body, "rotation:y", TAU, 0.4).from(0.0)
	t.tween_property(_body, "position:y", 0.08, 0.2).set_trans(Tween.TRANS_SINE)
