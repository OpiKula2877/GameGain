class_name TankModel
extends Node3D
## Tank jednoho hráče: korba, věž s figurkou, nabitá rána v hlavni a ochranná bublina.

const BARREL := 0.86
const SIZE := 1.28
const GUN := 0.76

var pawn: Pawn

var _hull: Node3D
var _turret: Node3D
var _round: MeshInstance3D
var _shield: MeshInstance3D
var _color: Color
var _recoil := 0.0
var _wreck := false
var _flight := 0.0
var _drop := 0.0
var _time := 0.0
var _dust := 0.0


func _init(color: Color) -> void:
	_color = color
	scale = Vector3.ONE * SIZE
	_hull = Look.add(self, "tank_korba")
	_turret = Look.add(self, "tank_vez", Vector3(0, 0.45, 0))
	for part: Node3D in [_hull, _turret]:
		Look.paint(part, color)
	_round = Shapes.add(_turret, Shapes.ball(0.075), Color.WHITE, Vector3(0, 0.15, BARREL), Vector3.ZERO, 3.0)
	_shield = Shapes.add(self, Shapes.ball(0.95), color, Vector3(0, 0.35, 0))
	var glass := _shield.material_override as StandardMaterial3D
	glass.albedo_color = Color(color, 0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.rim_enabled = true
	glass.emission_enabled = true
	glass.emission = color
	glass.emission_energy_multiplier = 0.5
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Figurka sedí ve věži.
func seat(who: Pawn) -> void:
	pawn = who
	pawn.ring.visible = false


func turret() -> Node3D:
	return _turret


func muzzle() -> Vector3:
	return _turret.to_global(Vector3(0, 0.15, BARREL))


func fire() -> void:
	_recoil = 1.0


## Zásah: věž i s figurkou vyletí, na místě zůstane očouzená korba.
func explode() -> void:
	_wreck = true
	_flight = 0.0
	Look.paint(_hull, Color("2c2530"))
	pawn.reach("nahoru", 0.1)


func back() -> void:
	_wreck = false
	_drop = 5.0
	_flight = 0.0
	Look.paint(_hull, _color)
	_turret.position = Vector3(0, 0.45, 0)
	_turret.rotation = Vector3(0, _turret.rotation.y, 0)
	pawn.reach("klid", 0.2)


func is_wreck() -> bool:
	return _wreck


## charge 0 až 1, shot_color podle počtu odrazů.
func drive(at: Vector2, facing: Vector2, speed: float, charge: float, shot_color: Color, safe: bool, delta: float) -> void:
	_time += delta
	_recoil = maxf(0.0, _recoil - delta * 4.0)
	_shield.visible = safe and not _wreck
	_shield.scale = Vector3.ONE * (1.0 + 0.05 * sin(_time * 12.0))
	_round.visible = charge >= 1.0 and not _wreck
	if _wreck:
		_fly(delta)
		return
	var material := _round.material_override as StandardMaterial3D
	material.albedo_color = shot_color
	material.emission = shot_color
	_round.scale = Vector3.ONE * (1.0 + 0.15 * sin(_time * 9.0))
	_drop = maxf(0.0, _drop - delta * 11.0)
	position = TankField.place(at, _drop)
	var turn := atan2(facing.x, facing.y)
	_turret.rotation.y = turn
	_hull.rotation.y = Smooth.angle(_hull.rotation.y, turn, 14.0, delta)
	var shiver := 0.012 if speed > 0.1 else 0.004
	_hull.position.y = shiver * sin(_time * 34.0)
	_hull.rotation.x = -0.1 * _recoil
	var back_way := Vector3(sin(turn), 0, cos(turn)) * -0.16 * _recoil
	_turret.position = Vector3(0, 0.45 + _hull.position.y, 0) + back_way
	_puff(speed, turn, delta)


func _puff(speed: float, turn: float, delta: float) -> void:
	_dust -= delta
	if speed < 1.0 or _dust > 0.0:
		return
	_dust = 0.16
	var behind := position - Vector3(sin(turn), 0, cos(turn)) * 0.7 + Vector3(0, 0.1, 0)
	Look.burst(get_parent(), behind, [Color("b8aecb"), Color("9288ab")] as Array[Color], 5, 0.9, 0.1, false, 0.45)


func _fly(delta: float) -> void:
	_flight = minf(1.15, _flight + delta)
	_turret.position = Vector3(0.5 * _flight, 0.45 + 8.6 * _flight - 7.8 * _flight * _flight, 0.3 * _flight)
	if _flight < 1.15:
		_turret.rotate_object_local(Vector3(0.6, 0.3, 0.74).normalized(), delta * 9.0)
