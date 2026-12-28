class_name HokejbalBall
extends Node3D
## Míček, který se kutálí a při rychlé střele za sebou táhne světlou stopu.

const HEIGHT := 0.26

var _model: Node3D
var _tail: Node3D
var _paint: StandardMaterial3D
var _halo: MeshInstance3D


func _init() -> void:
	_model = Look.add(self, "hokejbal_micek", Vector3(0, HEIGHT, 0), 0.0, 1.08)
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_paint.albedo_color = Color(1.0, 0.62, 0.25, 0.0)
	_tail = Node3D.new()
	_tail.position.y = HEIGHT
	add_child(_tail)
	var cone := MeshInstance3D.new()
	cone.mesh = Shapes.cone(0.02, 0.22, 1.0)
	cone.rotation.x = PI / 2.0
	cone.position.z = -0.5
	cone.material_override = _paint
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tail.add_child(cone)
	# Tenký světlý kroužek, aby se míček neztratil u nohou.
	var torus := TorusMesh.new()
	torus.inner_radius = 0.33
	torus.outer_radius = 0.39
	torus.ring_segments = 6
	_halo = Shapes.add(self, torus, Color(1.0, 0.95, 0.8), Vector3(0, 0.03, 0), Vector3.ZERO, 0.9)
	_halo.scale.y = 0.2
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func roll(at: Vector2, speed: Vector2, delta: float) -> void:
	position = Vector3(at.x, 0, at.y)
	var fast := speed.length()
	if fast > 0.05:
		_model.basis = (Basis(Vector3(speed.y, 0, -speed.x).normalized(), fast * delta / HEIGHT) * _model.basis).orthonormalized().scaled(Vector3.ONE * 1.08)
		_tail.rotation.y = atan2(speed.x, speed.y)
	var power := clampf((fast - 7.0) / 9.0, 0.0, 1.0)
	_paint.albedo_color.a = 0.75 * power
	_tail.scale = Vector3(1, 1, maxf(0.05, fast * 0.11 * power))
