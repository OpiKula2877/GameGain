class_name HokejbalYard
## Plácek mezi garážemi: hřiště nakreslené křídou, dům s diváky v oknech a stožáry z lešení.

const HOUSE_Z := -5.5
const WINDOWS: Array[Vector3] = [Vector3(-6.0, 0.42, -6.05), Vector3(-3.3, 0.42, -6.05), Vector3(3.3, 0.42, -6.05), Vector3(6.0, 0.42, -6.05)]
const CHALK := Color(1.0, 0.98, 0.92)


static func build(world: Node3D) -> void:
	Look.plate(world, "beton", Vector2(60, 44), 0.35, Color(0.50, 0.46, 0.58))
	_court(world)
	Look.add(world, "hokejbal_mantinel")
	Look.add(world, "hokejbal_dum", Vector3(0, 0, HOUSE_Z))
	for side: float in [-1.0, 1.0]:
		Look.add(world, "hokejbal_reflektor", Vector3(side * 8.3, 0, -4.55), -side * 0.5)
		for i in 3:
			Look.add(world, "garaz", Vector3(side * 11.3, 0, -3.0 + i * 2.9), -side * PI / 2.0, 1.25)
	for spec: Array in [["popelnice", -1.75, -5.1, 1.2, 0.2], ["popelnice", 1.75, -5.1, 1.2, -0.1], ["sud", -9.0, 4.7, 1.1, 0.0],
			["ker", 8.9, 4.9, 1.0, 0.0], ["kocka", 7.35, -4.75, 1.2, -0.7]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])


static func _court(world: Node3D) -> void:
	var ground := MeshInstance3D.new()
	ground.mesh = _rounded(HokejbalRink.HALF + Vector2.ONE * 0.12, HokejbalRink.CORNER)
	ground.material_override = Look.world_surface("asfalt", 0.42, Color(0.40, 0.50, 0.46))
	ground.position.y = 0.012
	world.add_child(ground)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var crease := Look.plate(world, "asfalt", Vector2(1.5, 2.9), 0.42, Ui.PLAYER[p].darkened(0.12))
		crease.position = Vector3(side * (HokejbalRink.HALF.x - 0.75), 0.018, 0)
		_line(world, Vector2(0.09, 2.98), Vector3(side * (HokejbalRink.HALF.x - 1.5), 0.024, 0))
		for z: float in [-1.45, 1.45]:
			_line(world, Vector2(1.5, 0.09), Vector3(side * (HokejbalRink.HALF.x - 0.75), 0.024, z))
		_line(world, Vector2(0.12, 2.4), Vector3(side * HokejbalRink.HALF.x, 0.026, 0))
	_line(world, Vector2(0.1, HokejbalRink.HALF.y * 2.0), Vector3(0, 0.024, 0))
	_ring(world, 1.45, 0.1)
	_ring(world, 0.16, 0.16)


## Plocha s kulatými rohy, ať nekouká zpod obruby.
static func _rounded(half: Vector2, corner: float) -> ArrayMesh:
	var edge := PackedVector3Array()
	for q in 4:
		var middle := Vector2(1 if q in [0, 3] else -1, 1 if q < 2 else -1) * (half - Vector2.ONE * corner)
		for i in 13:
			var at := middle + Vector2.from_angle((q + i / 12.0) * PI / 2.0) * corner
			edge.append(Vector3(at.x, 0, at.y))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in edge.size():
		for point: Vector3 in [Vector3.ZERO, edge[i], edge[(i + 1) % edge.size()]]:
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.add_vertex(point)
	return tool.commit()


static func _line(world: Node3D, size: Vector2, at: Vector3) -> void:
	Look.plate(world, "omitka", size, 1.2, CHALK).position = at


static func _ring(world: Node3D, radius: float, width: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - width / 2.0
	torus.outer_radius = radius + width / 2.0
	torus.rings = 48
	torus.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = Look.world_surface("omitka", 1.2, CHALK)
	ring.scale.y = 0.1
	ring.position.y = 0.018
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ring)
