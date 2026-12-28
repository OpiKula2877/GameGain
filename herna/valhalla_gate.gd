class_name ValhallaGate
extends Node3D
## Zlatá brána a za ní obří brko. Používá ji mapa i minihra. Počátek je na zemi uprostřed otvoru.

const HALF := 2.2
const SWING := 1.92
const JOINT := Vector3(0, 0, -3.1)
## Kde se z brka kouří.
const EMBER := Vector3(0, 5.2, 0)
## Celé otevření včetně výtrysku konfet.
const SECONDS := 3.4
## Jak silně je zavřená brána nasvícená.
const CLOSED_GLOW := 1.8

var joint: Node3D

var _doors: Array[Node3D] = []
var _halo: ShaderMaterial
## Svítí na brko zepředu.
var _light: OmniLight3D
## Svítí na zlato před branou.
var _seam: OmniLight3D
var _smoke: GPUParticles3D
var _open := false


func _init() -> void:
	Look.add(self, "valhala_brana_ram")
	for side: float in [-1.0, 1.0]:
		_doors.append(Look.add(self, "valhala_brana_leva" if side < 0.0 else "valhala_brana_prava", Vector3(side * HALF, 0, 0)))
	joint = Look.add(self, "valhala_brko", JOINT)
	joint.visible = false
	_smoke = Look.smoke(1.5, 26, 4.5, Color(0.86, 0.95, 0.88, 0.42))
	_smoke.position = EMBER
	_smoke.emitting = false
	joint.add_child(_smoke)
	_halo = ShaderMaterial.new()
	_halo.shader = load("res://herna/shadery/svatozar.gdshader")
	var glow := QuadMesh.new()
	glow.size = Vector2(17, 17)
	var node := MeshInstance3D.new()
	node.mesh = glow
	node.material_override = _halo
	node.position = JOINT + Vector3(0, 3.0, -1.9)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("glow", true)
	add_child(node)
	_light = _lamp(JOINT + Vector3(0, 3.4, 1.9), 11.0)
	_seam = _lamp(Vector3(0, 3.4, 2.6), 8.0)
	_seam.light_energy = CLOSED_GLOW


func is_open() -> bool:
	return _open


## Otevře bránu rovnou, třeba po načtení partie.
func open_now() -> void:
	_open = true
	joint.visible = true
	joint.position = JOINT
	_smoke.emitting = true
	_swing(1.0)
	_shine(1.0)


## Světlo ve škvíře, křídla se rozletí a z mlhy vyjede brko.
func open() -> void:
	if _open:
		return
	_open = true
	joint.visible = true
	joint.position = JOINT + Vector3(0, -2.6, 0)
	var t := create_tween()
	t.tween_method(_rattle, 0.0, 1.0, 0.7)
	t.tween_callback(func() -> void:
		Look.burst(self, Vector3(0, 2.2, -0.6), [Color(3.0, 2.2, 0.8), Color(2.4, 1.4, 0.4)] as Array[Color], 90, 7.0, 0.12, true, 1.6))
	t.tween_method(_swing, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(_shine, 0.0, 1.0, 1.1)
	t.parallel().tween_property(joint, "position", JOINT, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		_smoke.emitting = true
		for side: float in [-1.0, 1.0]:
			Look.burst(self, Vector3(side * 2.9, 4.4, 0.6), [Color("ffd35e"), Color("7fe04a"), Color("fff3d0"), Color("3fd8c0")] as Array[Color],
					90, 7.5, 0.13, false, 2.4))
	t.tween_interval(SECONDS - 2.2)
	await t.finished


func _swing(k: float) -> void:
	_doors[0].rotation.y = SWING * k
	_doors[1].rotation.y = -SWING * k


## Křídla se chvějí a škvírou mezi nimi se dere světlo.
func _rattle(k: float) -> void:
	var shiver := 0.02 * k * sin(k * 70.0) + 0.03 * k
	_doors[0].rotation.y = shiver
	_doors[1].rotation.y = -shiver
	_seam.light_energy = CLOSED_GLOW + 2.7 * k


func _shine(k: float) -> void:
	_halo.set_shader_parameter("power", k)
	_light.light_energy = 1.3 * k
	_seam.light_energy = 4.5 - 2.0 * k


func _lamp(at: Vector3, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffc861")
	lamp.light_energy = 0.0
	lamp.light_specular = 0.3
	lamp.omni_range = reach
	lamp.position = at
	add_child(lamp)
	return lamp
