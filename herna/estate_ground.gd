class_name EstateGround
extends Node3D
## Tři terasy sídliště: parkoviště, dvůr a pasáž, mezi nimi opěrné zdi.

const HALF := 60.0
const ROAD := Vector2(15.6, 19.4)


func _init(random: RandomNumberGenerator) -> void:
	_top("asfalt", Rect2(-HALF, EstateGeometry.YARD_EDGE, HALF * 2, 22), 0.0, 0.34, Color("8a8fa6"), 0.55)
	_top("trava", Rect2(-HALF, EstateGeometry.ARCADE_EDGE, HALF * 2, EstateGeometry.YARD_EDGE - EstateGeometry.ARCADE_EDGE),
			EstateGeometry.Y_YARD, 0.42, Color("a9c49a"), 0.0)
	_top("asfalt", Rect2(-110, -110, 220, 110 + EstateGeometry.ARCADE_EDGE), EstateGeometry.Y_ARCADE, 0.3, Color("9a9db0"), 0.6)
	_wall(EstateGeometry.YARD_EDGE, 0.0, EstateGeometry.Y_YARD)
	_wall(EstateGeometry.ARCADE_EDGE, EstateGeometry.Y_YARD, EstateGeometry.Y_ARCADE)
	_paint_parking()
	var free := func(x: float, z: float) -> bool: return EstateGround.clear_of_path(Vector3(x, 0, z), 1.1)
	var grass := Ground.meadow(Rect2(-16, 2.2, 32, 5.9), 9000, free, random)
	grass.position.y = EstateGeometry.Y_YARD
	add_child(grass)


## Výška země v daném místě.
static func level(p: Vector3) -> float:
	if p.z > EstateGeometry.YARD_EDGE:
		return 0.0
	return EstateGeometry.Y_YARD if p.z > EstateGeometry.ARCADE_EDGE else EstateGeometry.Y_ARCADE


## Je místo na zemi aspoň gap od středu cesty? Nadzemní patra se nepočítají.
static func clear_of_path(p: Vector3, gap: float) -> bool:
	var s := 0.0
	while s < EstateGeometry.section_start("leseni"):
		var q := EstateGeometry.at(s)
		if Vector2(p.x - q.x, p.z - q.z).length() < gap:
			return false
		s += 0.3
	return true


func _top(texture_name: String, area: Rect2, y: float, repeat: float, tint: Color, wet: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/mokro.gdshader")
	for pair: Array in [["color_map", "barva"], ["normal_map", "normal"], ["orm_map", "orm"]]:
		mat.set_shader_parameter(pair[0], Look.texture(texture_name, pair[1]))
	mat.set_shader_parameter("large", Look.texture("omitka", "barva"))
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("repeat", repeat)
	mat.set_shader_parameter("wet", wet)
	var plane := PlaneMesh.new()
	plane.size = area.size
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = mat
	node.position = Vector3(area.get_center().x, y, area.get_center().y)
	add_child(node)


func _wall(z: float, bottom: float, top: float) -> void:
	var stone := Look.world_surface("beton", 0.45, Color("a09cad"))
	_box(Vector3(HALF * 2, top - bottom + 0.3, 0.3), Vector3(0, (top + bottom - 0.3) / 2.0, z - 0.13), stone)
	# Římsa se u schodů přeruší, ať o ni nikdo nezakopne.
	var cap := Look.world_surface("beton", 0.8, Color("c4b9cf"))
	var gate := 9.3 if z > 5.0 else -9.3
	for side: float in [-1.0, 1.0]:
		var a := gate + side * 1.55
		var b := side * HALF
		_box(Vector3(absf(b - a), 0.12, 0.42), Vector3((a + b) / 2.0, top + 0.02, z - 0.1), cap)


func _box(size: Vector3, pos: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = material
	node.position = pos
	add_child(node)


## Bílé čáry stání a přerušovaná čára na silnici.
func _paint_parking() -> void:
	var white := Look.world_surface("omitka", 0.9, Color("d8d6e6"))
	for i in 11:
		_line(Vector3(-9.0 + 1.9 * i, 0.012, 13.9), Vector2(0.09, 2.7), white)
	_line(Vector3(0.5, 0.012, 12.56), Vector2(19.1, 0.09), white)
	var curb := Look.world_surface("beton", 0.8, Color("b9aec2"))
	_box(Vector3(HALF * 2, 0.16, 0.22), Vector3(0, 0.05, ROAD.x), curb)
	for i in 24:
		_line(Vector3(-HALF + 5.0 * i, 0.012, (ROAD.x + ROAD.y) / 2.0), Vector2(2.4, 0.14), white)


func _line(pos: Vector3, size: Vector2, material: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = material
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
