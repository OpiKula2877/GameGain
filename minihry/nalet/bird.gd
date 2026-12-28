class_name NaletBird
extends Node3D
## Bitevní holub s jezdcem, na zemi pod ním terč, kam by teď dopadl náklad, a tři kuličky zásoby.

const Logic := preload("res://minihry/nalet/logic.gd")
const FLY := 2.3
const SIZE := 0.86

var pawn: Pawn
## Terč leží ve scéně, ne na holubovi, aby se s ním nenakláněl.
var aim: Node3D

var _player: int
var _body: Node3D
var _wings: Array[Node3D] = []
var _dots: Array[MeshInstance3D] = []
var _flap := 0.0
var _last_speed := Vector2.ZERO
var _turn := 0.0
var _roll := 0.0
var _pitch := 0.0
var _dip := 0.0


func _init(player: int, rider: Pawn) -> void:
	_player = player
	pawn = rider
	_flap = player * 1.7
	_turn = PI / 2.0 if player == 0 else -PI / 2.0
	_body = Node3D.new()
	_body.scale = Vector3.ONE * SIZE
	_body.rotation.y = _turn
	_body.position.y = FLY
	add_child(_body)
	var model := Look.add(_body, "nalet_holub")
	Look.paint(model, Ui.PLAYER[player])
	for side: float in [1.0, -1.0]:
		var wing := Look.add(_body, "nalet_kridlo", Vector3(side * 0.42, 0.24, -0.02))
		wing.scale.x = side
		_wings.append(wing)
	rider.ring.visible = false
	rider.position = Vector3(0, 0.44, -0.1)
	_body.add_child(rider)
	rider.reach("vpred", 0.01)
	_build_aim()


func _build_aim() -> void:
	aim = Node3D.new()
	aim.position.y = 0.14
	add_child(aim)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.76
	torus.ring_segments = 8
	var ring := _glowing(torus, Ui.PLAYER[_player], 1.5)
	ring.scale.y = 0.35
	# Tmavý podklad, ať je terč vidět i na světlém chodníku.
	var under := TorusMesh.new()
	under.inner_radius = 0.54
	under.outer_radius = 0.84
	under.ring_segments = 8
	var shade := _glowing(under, Ui.INK, 0.0)
	shade.scale.y = 0.1
	shade.position.y = -0.03
	for i in 4:
		var tick := _glowing(Shapes.box(Vector3(0.26, 0.05, 0.1)), Ui.PLAYER[_player], 1.5)
		tick.position = Vector3(0.62, 0, 0).rotated(Vector3.UP, i * PI / 2.0)
		tick.rotation.y = i * PI / 2.0
	for i in Logic.LOAD:
		var dot := _glowing(Shapes.ball(0.17), Color.WHITE, 0.9)
		dot.position = Vector3((i - 1) * 0.4, 0.06, 1.1 - absf(i - 1) * 0.08)
		_dots.append(dot)


func _glowing(mesh: Mesh, color: Color, glow: float) -> MeshInstance3D:
	var m := Shapes.add(aim, mesh, color, Vector3.ZERO, Vector3.ZERO, glow)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Poloha a rychlost podle logiky.
func fly(at: Vector2, speed: Vector2, load: int, delta: float) -> void:
	position = Vector3(at.x, 0, at.y)
	if delta <= 0.0:
		return
	var pull := (speed - _last_speed) / delta
	_last_speed = speed
	var way := Vector2(sin(_turn), cos(_turn))
	if speed.length() > 0.6:
		_turn = Smooth.angle(_turn, atan2(speed.x, speed.y), 9.0, delta)
	_roll = Smooth.num(_roll, clampf(way.cross(pull) * 0.03, -0.6, 0.6), 7.0, delta)
	_pitch = Smooth.num(_pitch, speed.length() * 0.035, 6.0, delta)
	_dip = Smooth.num(_dip, 0.0, 9.0, delta)
	_flap += delta * (9.0 + speed.length() * 0.9)
	var beat := sin(_flap)
	_body.position.y = FLY - beat * 0.09 + _dip
	_body.rotation = Vector3(_pitch, _turn, _roll)
	for i in 2:
		_wings[i].rotation.z = (beat * 0.5 + 0.12) * (1.0 if i == 0 else -1.0)
	aim.position = Vector3(speed.x, 0, speed.y) * Logic.FLIGHT + Vector3(0, 0.14, 0)
	show_load(load)


func show_load(load: int) -> void:
	for i in Logic.LOAD:
		_dots[i].visible = i < load


## Holub se při shozu lehce nadnese a při nárazu propadne.
func jolt(up: float) -> void:
	_dip = up
