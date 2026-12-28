class_name Pawn
extends Node3D
## Figurka z modelu v assets/modely, výška kolem 1,2.

## Kam si figurka nasazuje pokrývku hlavy.
const HEAD := {"bob": Vector3(0, 1.06, 0), "babka": Vector3(0, 1.0, -0.02), "kapr": Vector3(0, 1.04, -0.03),
		"pepa": Vector3(0, 1.08, 0), "zdenda": Vector3(0, 1.14, -0.04), "lubos": Vector3(-0.02, 1.13, -0.04)}

var id: String
var down := false
var ring: MeshInstance3D
## Tělo hýbou krátké animace (skok, pád), figuru uvnitř průběžný pohyb (chůze, náklon hlavy).
var _body: Node3D
var _figure: Node3D
var _arms: PawnArms
var _tilt: Tween
var _reach: Tween
var _pose := "klid"
var _mood: Tween
var _step := 0.0
var _pace := 0.0


func _init(character: String, player: int) -> void:
	id = character
	var torus := TorusMesh.new()
	torus.inner_radius = 0.37
	torus.outer_radius = 0.47
	ring = Shapes.add(self, torus, Ui.PLAYER[player], Vector3(0, 0.05, 0), Vector3.ZERO, 0.9)
	_body = Node3D.new()
	_body.position.y = 0.08
	add_child(_body)
	_figure = Node3D.new()
	_body.add_child(_figure)
	var model := Look.model(id)
	_figure.add_child(model)
	_arms = PawnArms.new(model, id)
	if id == "bob":
		var smoke := Look.smoke(0.2, 16, 2.6)
		smoke.position.y = 1.1
		_figure.add_child(smoke)


## Věc na hlavu, drží se těla.
func wear(thing: String, size := 1.0) -> Node3D:
	return Look.add(_figure, thing, HEAD[id], 0.0, size)


## Věc postavená ve scéně se začne hýbat s tělem.
func hold(thing: Node3D) -> void:
	thing.reparent(_figure)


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


# --- Průběžný pohyb a nálada ---

## Kolébavá chůze. Volá se každý snímek, speed = rychlost ve světě figurky (3 je klus). Nula ji uklidní.
func stride(speed: float, delta: float) -> void:
	_pace = lerpf(_pace, clampf(speed / 3.0, 0.0, 1.6), 1.0 - exp(-delta * 12.0))
	if _pace < 0.01:
		_figure.rotation.z = 0.0
		_figure.position.y = 0.0
		return
	_step += delta * (5.0 + 8.0 * _pace)
	_figure.rotation.z = sin(_step) * 0.16 * minf(_pace, 1.0)
	_figure.position.y = absf(cos(_step)) * 0.09 * minf(_pace, 1.0)


## Natočí figurku do směru pohybu na desce x, z.
func face(way: Vector2, delta: float, speed := 12.0) -> void:
	if way.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), 1.0 - exp(-delta * speed))


## Ruce: "vpred", "nahoru", "stranou", "dolu" nebo "klid". side 0 vlevo, 1 vpravo, −1 obě.
## Stejná póza podruhé nic nedělá, takže se smí volat každý snímek.
func reach(pose: String, seconds := 0.18, side := -1) -> void:
	if side < 0 and pose == _pose:
		return
	_pose = pose if side < 0 else ""
	if side < 0 and _reach:
		_reach.kill()
	var t := create_tween().set_parallel()
	if side < 0:
		_reach = t
	for s in 2:
		if side < 0 or side == s:
			t.tween_property(_arms.arm(s), "quaternion", _arms.turn(s, pose), seconds) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Zmáčkne se a zase napruží, třeba po nárazu nebo dopadu.
func squash(power := 1.0) -> void:
	var t := create_tween()
	t.tween_property(_figure, "scale", Vector3(1.0 + 0.3 * power, 1.0 - 0.35 * power, 1.0 + 0.3 * power), 0.07)
	t.tween_property(_figure, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Svěsí hlavu, nebo ji zase zvedne.
func slump(on := true) -> void:
	if _mood:
		_mood.kill()
	_mood = create_tween().set_parallel()
	_mood.tween_property(_figure, "rotation:x", 0.42 if on else 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mood.tween_property(_figure, "scale:y", 0.93 if on else 1.0, 0.4)
	reach("dolu" if on else "klid", 0.35)
