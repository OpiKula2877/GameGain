extends Node3D
## Jeden talíř ve scéně: trup, paprsek, kráva pod břichem a kruh na zemi, podle kterého se míří.
## Uzel sám leží na zemi pod lodí, trup je nad ním.

const HEIGHT := 2.5
## Naložená kráva visí tak nízko, aby ji talíř při pohledu shora nezakryl.
const HANG := 0.6
const HANG_FAT := 0.42
const COW := 0.55
const COW_FAT := 0.78

## Sem patří figurka pilota.
var hull := Node3D.new()
## Kráva, která visí pod lodí.
var cow: Node3D
var _beam: MeshInstance3D
var _core: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _mark: MeshInstance3D
var _power := 0.0
var _swing := Vector2.ZERO
var _age := 0.0


func _init(color: Color, beam_radius: float) -> void:
	add_child(hull)
	hull.position.y = HEIGHT
	Look.paint(Look.add(hull, "ufo_talir"), color, 0.35)
	_beam = _cone(Color(color, 0.30), beam_radius, 0.3)
	_core = _cone(Color(1.0, 0.97, 0.8, 0.22), beam_radius * 0.55, 0.16)
	for i in 3:
		_rings.append(_ring(color, beam_radius, 0.035, 1.2))
	_mark = _ring(color, beam_radius, 0.045, 0.7)
	_mark.position.y = 0.04
	cow = Look.add(self, "krava")
	cow.visible = false


## Kráva na louce i pod lodí. Vykrmená je širší a má pod sebou zlatý kruh.
static func dress(node: Node3D, fat: bool) -> void:
	var size := COW_FAT if fat else COW
	node.scale = Vector3(size * (1.25 if fat else 1.0), size, size)


static func add_halo(node: Node3D) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.08
	return Shapes.add(node, torus, Ui.GOLD, Vector3(0, 0.05, -0.4), Vector3.ZERO, 1.6)


func _cone(color: Color, bottom: float, top: float) -> MeshInstance3D:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mesh := Shapes.cone(bottom, top, HEIGHT)
	mesh.radial_segments = 48
	mesh.cap_top = false
	mesh.material = glow
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = HEIGHT / 2.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _ring(color: Color, radius: float, thick: float, glow: float) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - thick
	torus.outer_radius = radius + thick
	var node := Shapes.add(self, torus, color, Vector3.ZERO, Vector3.ZERO, glow)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## lift je výška zvedané krávy 0 až 1, cargo naložená kráva nebo prázdno.
func show_state(vel: Vector2, beam: bool, stunned: bool, cargo: Dictionary, delta: float) -> void:
	_age += delta
	# Naloženou krávu drží úzký zbytek paprsku.
	_power = Smooth.num(_power, 1.0 if beam else (0.0 if cargo.is_empty() else 0.5), 16.0, delta)
	for node in [_beam, _core]:
		node.visible = _power > 0.02
		node.scale = Vector3(_power, 1.0, _power)
	for i in _rings.size():
		var up := fmod(_age * 0.9 + i / 3.0, 1.0)
		_rings[i].visible = beam
		_rings[i].position.y = up * HEIGHT
		_rings[i].scale = Vector3.ONE * lerpf(1.0, 0.33, up) * _power
	_mark.scale = Vector3.ONE * (1.0 + 0.05 * sin(_age * 5.0))
	hull.position.y = HEIGHT + 0.07 * sin(_age * 2.6 + position.x)
	hull.rotation.x = Smooth.num(hull.rotation.x, vel.y * 0.055, 9.0, delta)
	hull.rotation.z = Smooth.num(hull.rotation.z, -vel.x * 0.055 + (0.28 * sin(_age * 24.0) if stunned else 0.0), 9.0 if not stunned else 30.0, delta)
	cow.visible = not cargo.is_empty()
	if cow.visible:
		_swing = _swing.lerp(-vel * 0.07, 1.0 - exp(-5.0 * delta))
		dress(cow, cargo.fat)
		cow.position = Vector3(_swing.x, (HANG_FAT if cargo.fat else HANG) + 0.05 * sin(_age * 3.1), _swing.y)
		cow.rotation = Vector3(_swing.y, PI / 2.0 + 0.25 * sin(_age * 2.0), -_swing.x)
