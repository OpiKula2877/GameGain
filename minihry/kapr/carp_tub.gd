class_name CarpTub
extends Node3D
## Vana s kaprem, prut a tlakoměr jednoho hráče. side je −1 vlevo, 1 vpravo, hráč stojí na vnějším konci.

const Logic := preload("res://minihry/kapr/logic.gd")
const CENTER := 3.3
const SURFACE := 1.16
const HAND := Vector3(5.72, 1.78, 0.42)
const JOINTS := 6
const SEGMENT := 0.4
const LINE_CALM := Color("eaf6ff")

var carp: Node3D
var side := 1.0

var _tail: Node3D
var _water: ShaderMaterial
var _rod: Node3D
var _joints: Array[Node3D] = []
var _tip: Node3D
var _line: MeshInstance3D
var _paint: StandardMaterial3D
var _float: Node3D
var _needle: Node3D
var _duck: Node3D
var _state := ""
var _tension := 0.0
var _force := 0.0
var _pulled := 0.0
var _goal := 0.0
var _shown := 0.0
var _time := 0.0
## Kapr už není ve vaně, hýbe s ním scéna.
var caught := false
## Oslavné skoky kapra, který zůstal ve vaně.
var leaping := false


func _init(player: int) -> void:
	side = -1.0 if player == 0 else 1.0
	_time = player * 1.7
	Look.paint(Look.add(self, "kapr_vana", Vector3(side * CENTER, 0, 0)), Ui.PLAYER[player])
	Look.add(self, "kapr_kohout", Vector3(side * (CENTER - 2.02), 1.42, 0), side * PI / 2.0, 0.95)
	Look.add(self, "kapr_stolicka", Vector3(side * 6.35, 0, 0.25), 0.4, 1.15)
	_duck = Look.add(self, "kachna", Vector3(side * (CENTER - 1.3), SURFACE - 0.06, 0.45), side * 0.6, 0.34)
	_build_water()
	carp = Node3D.new()
	carp.scale = Vector3.ONE * 1.02
	add_child(carp)
	Look.add(carp, "kapr_ryba")
	_tail = Look.add(carp, "kapr_ocas", Vector3(0, 0, -0.82))
	_build_gauge(player)
	_build_rod(player)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.8, 1.62)
	plane.subdivide_width = 70
	plane.subdivide_depth = 30
	_water = CarpBathroom._shader("vana_voda")
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = _water
	node.position = Vector3(side * CENTER, SURFACE, 0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _build_gauge(player: int) -> void:
	var gauge := Look.add(self, "kapr_manometr", Vector3(side * CENTER, 4.35, -2.75), 0.0, 1.12)
	_needle = Look.add(gauge, "kapr_rucicka", Vector3(0, 0, 0.24))
	Shapes.add(gauge, Shapes.ball(0.12), Ui.PLAYER[player], Vector3(0, -0.52, 0.16), Vector3.ZERO, 0.4)


func _build_rod(player: int) -> void:
	_rod = Node3D.new()
	_rod.position = HAND * Vector3(side, 1, 1)
	add_child(_rod)
	Look.add(_rod, "kapr_prut", Vector3(0, -0.2, 0), side * -0.7, 1.15)
	var parent: Node3D = _rod
	for i in JOINTS:
		var joint := Node3D.new()
		joint.position.y = 0.5 if i == 0 else SEGMENT
		parent.add_child(joint)
		var thick := 0.045 * (1.0 - i / float(JOINTS + 1))
		Shapes.add(joint, Shapes.cone(thick, thick * 0.82, SEGMENT), Ui.PLAYER[player] if i % 2 == 0 else Color("fff4dc"), Vector3(0, SEGMENT / 2.0, 0))
		_joints.append(joint)
		parent = joint
	_tip = Node3D.new()
	_tip.position.y = SEGMENT
	parent.add_child(_tip)
	_paint = Shapes.material(LINE_CALM, 0.35)
	_line = MeshInstance3D.new()
	_line.mesh = Shapes.cone(0.022, 0.022, 1.0)
	_line.material_override = _paint
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_float = Node3D.new()
	add_child(_float)
	Shapes.add(_float, Shapes.ball(0.15), Color("f7f3ea"))
	Shapes.add(_float, Shapes.cone(0.152, 0.05, 0.16), Color("e8323a"), Vector3(0, 0.09, 0))
	Shapes.add(_float, Shapes.cone(0.02, 0.02, 0.3), Color("e8323a"), Vector3(0, 0.25, 0))


func show_state(state: String, tension: float, force: float, pulled: float) -> void:
	if _state == "":
		_shown = tension
		_pulled = pulled
	_state = state
	_tension = tension
	_force = force
	_goal = pulled


## Místo nad kaprem, kam patří nápisy a cákance.
func above() -> Vector3:
	return Vector3(carp.position.x, SURFACE + 0.5, 0.3)


func _process(delta: float) -> void:
	_time += delta
	if _state == "":
		return
	_pulled = Smooth.num(_pulled, _goal, 5.0, delta)
	_shown = Smooth.num(_shown, _tension if _state == "boj" else 0.0, 14.0, delta)
	var fight: bool = _state == "boj" and not leaping
	if not caught:
		_swim(delta, fight)
	_bend(delta, fight)
	_string(fight)
	var tremble := 0.02 * sin(_time * 60.0) if _shown > Logic.GREEN_HIGH else 0.0
	_needle.rotation.z = lerpf(PI * 0.75, -PI * 0.75, clampf(_shown + tremble, 0.0, 1.0))
	_water.set_shader_parameter("fish", Vector2(carp.position.x - side * CENTER, carp.position.z) if not caught else Vector2.ZERO)
	_water.set_shader_parameter("power", (0.25 + 0.75 * _force if fight or leaping else (0.7 if _state == "zabral" else 0.1)) if not caught else 0.1)
	_duck.position.y = SURFACE - 0.06 + (0.05 + 0.09 * _force * float(fight)) * sin(_time * 5.0)
	_duck.rotation.z = 0.2 * sin(_time * 4.1)


## Kapr: při čekání se plíží pod hladinou, při boji mlátí ocasem a jede k hráči.
func _swim(delta: float, fight: bool) -> void:
	var goal := Vector3(side * (CENTER + 0.5 * sin(_time * 0.7)), 0.86, 0.18 * sin(_time * 1.4))
	var turn := side * PI / 2.0 * (1.0 if cos(_time * 0.7) > 0.0 else -1.0)
	var wag := 0.35 * sin(_time * 5.0)
	var tilt := 0.0
	# Pod hladinou se plíží přikrčený, jinak by koukal dnem ven.
	var tall := 0.55
	if fight:
		tall = 1.0
		var rage := 0.4 + 0.6 * _force
		goal = Vector3(side * lerpf(CENTER - 0.95, CENTER + 0.95, _pulled), 1.12 + 0.12 * _shown + 0.1 * sin(_time * 9.0) * rage, 0.16 * sin(_time * 6.0) * rage)
		turn = side * (PI / 2.0 - 0.3) + 0.3 * sin(_time * 8.0) * rage
		wag = 0.75 * sin(_time * (12.0 + 12.0 * _force)) * rage
		tilt = -0.12 - 0.3 * _shown
	elif _state == "zabral":
		goal = Vector3(side * (CENTER + 0.1), 1.0, 0)
		tall = 0.75
		turn = side * 1.2
		tilt = -0.2
	elif leaping:
		tall = 1.0
		var jump := absf(sin(_time * 2.6))
		goal = Vector3(side * (CENTER + 0.5 * cos(_time * 2.6)), 0.8 + 1.5 * jump, 0)
		tilt = -0.7 * cos(_time * 5.2)
		wag = 0.8 * sin(_time * 16.0)
	if _state == "boj" or leaping:
		carp.position = Smooth.vec(carp.position, goal, 12.0, delta)
	else:
		carp.position = Smooth.vec(carp.position, goal, 5.0, delta)
	carp.rotation = Vector3(Smooth.num(carp.rotation.x, tilt, 9.0, delta), Smooth.angle(carp.rotation.y, turn, 7.0, delta), 0)
	carp.scale.y = Smooth.num(carp.scale.y, 1.02 * tall, 8.0, delta)
	_tail.rotation.y = wag


## Kapr rovnou na místě, bez doplouvání.
func settle() -> void:
	carp.position = Vector3(side * lerpf(CENTER - 0.95, CENTER + 0.95, _pulled), 1.1 if _state == "boj" else 0.86, 0)
	carp.scale.y = 1.02 if _state == "boj" else 0.56
	carp.rotation.y = side * PI / 2.0


## Prut zmizí, úlovek se drží oběma rukama.
func catch_it() -> void:
	caught = true
	carp.scale.y = 1.02
	_rod.visible = false


func wag(power: float) -> void:
	_tail.rotation.y = power * sin(_time * 14.0)


func _bend(delta: float, fight: bool) -> void:
	var lean := 0.42 - 0.3 * _shown if fight else 0.62
	_rod.rotation.z = Smooth.num(_rod.rotation.z, side * lean, 10.0, delta)
	for joint in _joints:
		joint.rotation.z = side * (0.03 + 0.3 * _shown)


func _string(fight: bool) -> void:
	var visible_now := _state != "prasklo" and not caught and not leaping
	_line.visible = visible_now
	_float.visible = visible_now and not fight
	if not visible_now:
		return
	var from := to_local(_tip.global_position)
	var to := carp.position + carp.basis * Vector3(0, -0.04, 0.95)
	if not fight:
		var dip := 0.34 if _state == "zabral" else -0.02
		_float.position = Vector3(side * (CENTER + 0.45), SURFACE - dip + 0.03 * sin(_time * 3.0), 0.25)
		_float.rotation.z = 0.25 * sin(_time * 1.7)
		to = _float.position + Vector3(0, 0.3, 0)
	var along := to - from
	_line.transform = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())).scaled_local(Vector3(1, along.length(), 1)), (from + to) / 2.0)
	var tint := LINE_CALM
	if fight and _shown > Logic.GREEN_HIGH:
		tint = Ui.ROSE
	elif fight and _shown >= Logic.GREEN_LOW:
		tint = Ui.LEAF
	_paint.albedo_color = tint
	_paint.emission = tint
