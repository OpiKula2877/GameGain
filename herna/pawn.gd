class_name Pawn
extends Node3D
## Figurka z modelu v assets/modely, výška kolem 1,2.

## Kam si figurka nasazuje pokrývku hlavy.
const HEAD := {"bob": Vector3(0, 1.06, 0), "babka": Vector3(0, 1.0, -0.02), "kapr": Vector3(0, 1.04, -0.03),
		"pepa": Vector3(0, 1.08, 0), "zdenda": Vector3(0, 1.14, -0.04), "lubos": Vector3(-0.02, 1.13, -0.04)}

var id: String
var down := false
var ring: MeshInstance3D
var _body: Node3D
var _tilt: Tween


func _init(character: String, player: int) -> void:
	id = character
	var torus := TorusMesh.new()
	torus.inner_radius = 0.37
	torus.outer_radius = 0.47
	ring = Shapes.add(self, torus, Ui.PLAYER[player], Vector3(0, 0.05, 0), Vector3.ZERO, 0.9)
	_body = Node3D.new()
	_body.position.y = 0.08
	add_child(_body)
	_body.add_child(Look.model(id))
	if id == "bob":
		var smoke := Look.smoke(0.2, 16, 2.6)
		smoke.position.y = 1.1
		_body.add_child(smoke)


## Věc na hlavu, drží se těla.
func wear(thing: String, size := 1.0) -> Node3D:
	return Look.add(_body, thing, HEAD[id], 0.0, size)


## Věc postavená ve scéně se začne hýbat s tělem.
func hold(thing: Node3D) -> void:
	thing.reparent(_body)


## Nakloní tělo ve směru scény zleva doprava, prstenec zůstane ležet.
func sway(angle: float) -> void:
	_body.basis = Basis(basis.orthonormalized().inverse() * Vector3.BACK, angle)


## Svalí se na záda.
func fall() -> void:
	if not down:
		down = true
		_body.rotation = Vector3.ZERO
		_lean(-PI / 2.0, 0.16, 0.45, Tween.TRANS_BOUNCE)


func rise() -> void:
	if down:
		down = false
		_lean(0.0, 0.08, 0.35, Tween.TRANS_BACK)


func _lean(angle: float, height: float, seconds: float, style: Tween.TransitionType) -> void:
	if _tilt:
		_tilt.kill()
	_tilt = create_tween().set_parallel()
	_tilt.tween_property(_body, "rotation:x", angle, seconds).set_trans(style).set_ease(Tween.EASE_OUT)
	_tilt.tween_property(_body, "position:y", height, seconds)


func hop() -> void:
	var t := create_tween()
	t.tween_property(_body, "position:y", 0.6, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(_body, "position:y", 0.08, 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


func celebrate() -> void:
	var t := create_tween().set_loops(3)
	t.tween_property(_body, "position:y", 0.9, 0.2).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_body, "rotation:y", TAU, 0.4).from(0.0)
	t.tween_property(_body, "position:y", 0.08, 0.2).set_trans(Tween.TRANS_SINE)
