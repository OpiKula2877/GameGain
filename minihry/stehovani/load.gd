class_name StehovaniLoad
extends Node3D
## Gauč a dva, co ho nesou. Na schodech se nakloní podle toho, jak vysoko kdo stojí.

const SIZE := 1.12
const LIFT := 0.34

var _house: StehovaniHouse
var _pawns: Array[Pawn] = []
var _couch: Node3D
var _view := {}
var _at := Vector2.ZERO
var _angle := 0.0
var _lift := LIFT
var _tilt := 0.0
var _jolt := 0.0
var _down := false


func _init(house: StehovaniHouse, pawns: Array[Pawn]) -> void:
	_house = house
	_pawns = pawns
	_couch = Look.add(self, "stehovani_gauc")


func follow(view: Dictionary, at_once: bool) -> void:
	_view = view
	if at_once:
		_at = view.pos
		_angle = view.angle
		_pose(0.0)


func jolt() -> void:
	_jolt = 1.0


## Konec: gauč na zem, nebo se s ním praští.
func put_down(broken: bool, at_once: bool) -> void:
	_down = true
	_tilt = 0.3 if broken else 0.0
	if at_once:
		_lift = 0.0


## Střed gauče na obrazovce.
func middle() -> Vector2:
	return _at


func end(p: int) -> Vector2:
	return _at + Vector2.from_angle(_angle) * (StehovaniCouch.ARM if p == 1 else -StehovaniCouch.ARM)


func _process(delta: float) -> void:
	if _view.is_empty():
		return
	_at = _at.lerp(_view.pos, 1.0 - exp(-delta * 22.0))
	_angle = Smooth.angle(_angle, _view.angle, 22.0, delta)
	_jolt = maxf(0.0, _jolt - delta * 2.6)
	_lift = Smooth.num(_lift, 0.0 if _down else LIFT, 9.0, delta)
	_pose(delta)


func _pose(delta: float) -> void:
	var feet: Array[Vector3] = [_house.place(end(0)), _house.place(end(1))]
	for p in 2:
		var before := _pawns[p].position
		_pawns[p].position = feet[p]
		if delta > 0.0:
			_pawns[p].stride(Vector2(feet[p].x - before.x, feet[p].z - before.z).length() / delta * 1.5 if not _down else 0.0, delta)
		var to := feet[1 - p] - feet[p]
		var facing := atan2(to.x, to.z)
		# Na konci se oba otočí k divákovi.
		_pawns[p].rotation.y = lerp_angle(_pawns[p].rotation.y, 0.0, 1.0 - exp(-delta * 6.0)) if _down and delta > 0.0 else (0.0 if _down else facing)
		if not _down:
			_pawns[p].reach("vpred")
	var x := (feet[1] - feet[0]).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var basis_now := Basis(x, z.cross(x), z)
	_couch.basis = basis_now * Basis(Vector3.FORWARD, _tilt * (1.0 - _lift / LIFT) + 0.1 * _jolt * sin(_jolt * 24.0))
	# Pod středem může být hrana podesty, gauč do ní nesmí zapadnout.
	_couch.position = Vector3(0, maxf((feet[0].y + feet[1].y) / 2.0, _house.place(_at).y - 0.1) + _lift, 0) + Vector3(_at.x, 0.9 * _tilt * (1.0 - _lift / LIFT), _at.y)
