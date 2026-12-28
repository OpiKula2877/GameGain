class_name KocourBeam
extends Node3D
## Světlo z kocouřích očí. Plocha na zemi je spočítaná stejně jako pravidla, takže co svítí, to je vidět.

const Logic := preload("res://minihry/kocour/logic.gd")
const COLOR := Color("ffd86a")
const RAYS := 44

var _mesh := ArrayMesh.new()
var _floor := MeshInstance3D.new()
var _near: MeshInstance3D
var _spot := SpotLight3D.new()
var _power := 0.0


func _init() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	_floor.mesh = _mesh
	_floor.material_override = m
	_floor.position.y = 0.045
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor)
	# Kruh kolem kocoura, ve kterém myš vycítí.
	var ring := TorusMesh.new()
	ring.outer_radius = Logic.WHISKERS
	ring.inner_radius = Logic.WHISKERS - 0.05
	_near = Shapes.add(self, ring, COLOR, Vector3.ZERO, Vector3.ZERO, 0.7)
	_near.scale.y = 0.2
	_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.light_color = COLOR
	_spot.spot_angle = rad_to_deg(Logic.SIGHT_HALF_ANGLE) + 3.0
	_spot.spot_range = Logic.SIGHT + 1.2
	_spot.spot_attenuation = 0.5
	_spot.shadow_enabled = true
	add_child(_spot)


func shine(on: bool, at: Vector2, facing: Vector2, eyes: Vector3, delta: float) -> void:
	_power = move_toward(_power, float(on), delta * 4.0)
	visible = _power > 0.01
	if not visible:
		return
	_near.position = Vector3(at.x, 0.05, at.y)
	_spot.light_energy = 7.0 * _power
	_spot.look_at_from_position(eyes, Vector3(at.x + facing.x * 3.2, 0.1, at.y + facing.y * 3.2))
	_draw_floor(at, KocourFlat.fan(at, facing, Logic.SIGHT_HALF_ANGLE, Logic.SIGHT, RAYS))


func _draw_floor(at: Vector2, edge: PackedVector2Array) -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for i in edge.size() - 1:
		for p: Vector2 in [at, edge[i], edge[i + 1]]:
			points.append(Vector3(p.x, 0, p.y))
			# Ke konci dosahu slábne, ale okraj zůstane čitelný.
			colors.append(Color(COLOR, _power * lerpf(0.62, 0.2, minf(p.distance_to(at) / Logic.SIGHT, 1.0))))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
