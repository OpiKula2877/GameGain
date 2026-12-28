class_name EstateYard
extends Node3D
## Vybavení sídliště: parkoviště, dvůr, pasáž, lampy a domy kolem.

const PAINTS := ["d6402f", "e8b23a", "3f8fb8", "e9e2cf", "5aa05a", "8a4fa0"]
const DOORS := ["2a6f73", "c2553a", "d29a35", "4a5fa8", "7a3f74", "4f8a4c"]

## Místa, kde stoupá pára z kanálu, a kde sedí holubi. Oživí je EstateLife.
var manholes: Array[Vector3] = []
var _points: PackedVector3Array
var _stands: Array[Vector3]
var _random: RandomNumberGenerator


func _init(points: PackedVector3Array, stands: Array[Vector3], random: RandomNumberGenerator) -> void:
	_points = points
	_stands = stands
	_random = random
	_build_stop()
	_build_parking()
	_build_playground()
	_build_arcade()
	_build_site()
	_build_lamps()
	_build_surroundings()


## Přidá věc, jen když nestojí v cestě stánku.
func _put(name: String, pos: Vector3, turn := 0.0, size := 1.0, gap := 0.0) -> Node3D:
	for s in _stands:
		if gap > 0.0 and Vector2(s.x - pos.x, s.z - pos.z).length() < gap and absf(s.y - pos.y) < 1.5:
			return null
	return Look.add(self, name, pos, turn, size)


func _build_stop() -> void:
	_put("zastavka", Vector3(-11.2, 0, 9.3), 0.12)
	_put("autobus", Vector3(-15.0, 0, 11.6), -PI / 2 - 0.04, 1.12)
	_put("popelnice", Vector3(-13.6, 0, 9.0), 0.3)
	var glow := OmniLight3D.new()
	glow.light_color = Color("bfffe0")
	glow.light_energy = 1.8
	glow.omni_range = 3.6
	glow.position = Vector3(-11.1, 1.7, 9.8)
	add_child(glow)


func _car(pos: Vector3, turn: float, paint: int, gap := 0.0) -> void:
	var car := _put("auto", pos, turn, 1.0, gap)
	if car:
		Look.tint(car, "lak_auto", Color(PAINTS[paint]))


func _build_parking() -> void:
	for i in 3:
		_car(Vector3([-4.2, 0.9, 5.6][i], 0, 8.93), [PI / 2, -PI / 2 + 0.04, PI / 2][i], [2, 1, 4][i], 1.9)
	# Přední řada stání zůstává prázdná, tudy kouká kamera.
	_car(Vector3(14.6, 0, 12.6), -PI / 2 + 0.12, 0)
	for i in 6:
		var garage := _put("garaz", Vector3(13.4 + 1.62 * i, 0, 9.2), 0.0)
		Look.tint(garage, "lak_vrata", Color(DOORS[i]))
	_put("popelnice", Vector3(12.0, 0, 11.4), -0.4)
	_put("popelnice", Vector3(12.0, 0, 10.7), -0.2)
	for p: Vector3 in [Vector3(-0.55, 0.0, 13.4), Vector3(9.0, 0.0, 13.2)]:
		_put("kanal", p)
		manholes.append(p)


func _build_playground() -> void:
	var y := EstateGeometry.Y_YARD
	_put("prolezacka", Vector3(5.0, y, 3.6), 0.3, 1.05)
	_put("piskoviste", Vector3(2.6, y, 3.3), -0.1, 1.0)
	_put("houpacka", Vector3(-1.1, y, 2.85), 0.05, 0.95)
	_put("lavicka", Vector3(7.4, y, 4.3), 0.0)
	_put("pradlo", Vector3(-3.4, y, 6.75), 0.06, 0.95)
	_put("klepadlo", Vector3(-7.4, y, 6.9), 0.1, 0.95)
	_put("lavicka", Vector3(1.0, y, 7.55), PI, 0.9)
	_put("ker", Vector3(-0.8, y, 7.6), 0.7, 0.8)
	_put("ker", Vector3(-10.2, y, 7.2), 0.2, 1.1)
	_put("ker", Vector3(9.3, y, 3.2), 0.2, 1.0)
	for i in 3:
		var bin := _put("kontejner", Vector3(12.6 + 1.75 * i, y, 5.6), -0.12 + 0.1 * i, 1.05)
		Look.tint(bin, "guma_kontejner", [Color("d9a81c"), Color("2f7fc0"), Color("3f9a4a")][i])
	_put("vozik", Vector3(11.7, y, 4.0), 0.9, 1.05)


func _build_arcade() -> void:
	var y := EstateGeometry.Y_ARCADE
	_put("automat", Vector3(-8.75, y, -2.6), 0.18, 1.05)
	_put("budka", Vector3(-13.6, y, 0.2), 0.45, 1.0)
	_put("lavicka", Vector3(-11.6, y, -2.6), 0.3)
	for x: float in [-6.6, -2.2, 2.4]:
		_put("kvetinac", Vector3(x, y, 1.35), 0.2, 0.72)
	_put("vozik", Vector3(-10.2, y, -3.6), -0.6, 1.0)
	_put("kanal", Vector3(10.7, y, 0.2))
	manholes.append(Vector3(10.7, y, 0.2))
	var hood := OmniLight3D.new()
	hood.light_color = Color("6fe8ff")
	hood.light_energy = 1.3
	hood.omni_range = 3.2
	hood.position = Vector3(-9.0, y + 1.1, -1.6)
	add_child(hood)


## Staveniště pod schodišťovou věží.
func _build_site() -> void:
	var y := EstateGeometry.Y_ARCADE
	_put("michacka", Vector3(5.6, y, -2.3), -0.5, 0.95)
	_put("pytle", Vector3(7.4, y, -2.3), 0.2, 0.85)
	_put("zabrana", Vector3(10.8, y, -2.4), -0.35, 1.05)
	_put("zabrana", Vector3(-9.9, y, -5.6), 0.5, 1.0)


## Lampy stojí za cestou mezi políčky a sahají nejvýš tam, kudy kamera ještě nekouká.
func _build_lamps() -> void:
	for spot: Array in [[-6.4, 0.0, 9.35], [-1.7, 0.0, 9.35], [3.2, 0.0, 9.35], [7.6, 0.0, 9.35],
			[7.6, EstateGeometry.Y_YARD, 4.75], [3.7, EstateGeometry.Y_YARD, 5.05], [-5.6, EstateGeometry.Y_YARD, 2.6],
			[-9.5, EstateGeometry.Y_YARD, 2.75]]:
		var x := _free_x(spot[0], spot[1], spot[2])
		_lamp(Vector3(x, spot[1], spot[2]), 1.0)
	for x: float in [-24.0, -18.5, 19.0, 25.0]:
		_lamp(Vector3(x, EstateGeometry.Y_ARCADE, 0.6), 1.25, false)


## Nejbližší místo, kde lampa nestojí za políčkem ani u stánku. Stánku se vyhne vždycky.
func _free_x(x: float, y: float, z: float) -> float:
	var spare := x
	var found := false
	for k in 41:
		var t := x + 0.1 * (k / 2) * (1 if k % 2 == 0 else -1)
		var free := true
		for s in _stands:
			if absf(s.y - y) < 1.0 and absf(s.z - z) < 1.6 and absf(s.x - t) < 1.35:
				free = false
		if not free:
			continue
		if not found:
			spare = t
			found = true
		if _beside_fields(t, y, z):
			return t
	return spare


func _beside_fields(x: float, y: float, z: float) -> bool:
	for p in _points:
		if absf(p.y - y) < 1.0 and absf(p.z - z) < 3.4 and absf(p.x - x) < 0.62:
			return false
	return true


func _lamp(pos: Vector3, size: float, lit := true) -> void:
	var post := Look.add(self, "lampa", pos, 0.0, size)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 0.95
	cone.height = 2.15
	cone.radial_segments = 28
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.position = Vector3(0, 1.12, 0.6)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/kuzel.gdshader")
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.set_meta("glow", true)
	post.add_child(beam)
	if not lit:
		return
	var light := SpotLight3D.new()
	light.light_color = Color("ffbf73")
	light.light_energy = 5.0
	light.spot_range = 5.5
	light.spot_angle = 58.0
	light.spot_attenuation = 0.8
	light.position = Vector3(0, 2.15, 0.6)
	light.rotation.x = -PI / 2
	post.add_child(light)


func _build_surroundings() -> void:
	var y := EstateGeometry.Y_ARCADE
	_put("trafacka", Vector3(14.2, y, -1.4), -0.35, 1.1)
	# Za hlavním panelákem zůstává volno, ať má jeho střecha a neon čistou siluetu.
	for h: Array in [[-19.0, -10.5, 0.35, 1.75], [-28.0, -6.5, 0.55, 2.1], [18.5, -12.0, -0.35, 1.75], [27.5, -7.0, -0.55, 2.1],
			[-21.0, -30.0, 0.2, 2.1], [19.5, -32.0, -0.1, 2.1], [-32.0, -23.0, 0.3, 2.5], [31.0, -24.0, -0.3, 2.5],
			[39.0, -14.0, -0.6, 2.6], [-40.0, -13.0, 0.6, 2.6], [-31.0, -47.0, 0.2, 2.8], [-45.0, -38.0, 0.4, 3.0],
			[29.0, -48.0, -0.2, 2.8], [44.0, -38.0, -0.4, 3.0], [-56.0, -27.0, 0.6, 3.0], [57.0, -26.0, -0.6, 3.0]]:
		Look.add(self, "panelak", Vector3(h[0], y - 0.05, h[1]), h[2], h[3])
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		Look.add(self, "strom" if i % 3 else "jedle", Vector3(side * _random.randf_range(12.5, 34.0), y - 0.03,
				_random.randf_range(-44.0, -16.0)), _random.randf() * TAU, _random.randf_range(1.3, 1.9))
	_far_lamps()
	for t: Array in [[-15.0, 4.2, 1.35], [-19.2, 5.5, 1.6], [-23.5, 4.0, 1.4], [-14.0, 6.9, 1.1], [18.8, 4.2, 1.5], [22.5, 5.6, 1.7],
			[27.0, 4.0, 1.4], [-29.0, 6.0, 1.7], [32.0, 5.5, 1.6]]:
		Look.add(self, "strom" if _random.randf() < 0.7 else "jedle", Vector3(t[0], EstateGeometry.Y_YARD - 0.03, t[1]),
				_random.randf() * TAU, t[2])
	for i in 7:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * _random.randf_range(13.0, 30.0), y - 0.03, _random.randf_range(-3.5, -1.0))
		if absf(p.x) > 16.0 or side < 0.0:
			Look.add(self, "ker", p, _random.randf() * TAU, _random.randf_range(0.9, 1.4))
	for x: float in [-24.0, -20.4, 25.4]:
		_car(Vector3(x, y, 1.0), PI / 2, _random.randi() % PAINTS.size())


## Vzdálené pouliční lampy, jen tečky světla podél ulic.
func _far_lamps() -> void:
	var places: Array[Vector3] = []
	for row: float in [-17.0, -34.0, -52.0, -72.0]:
		for i in 22:
			places.append(Vector3(-75.0 + 7.0 * i + _random.randf_range(-1.0, 1.0), EstateGeometry.Y_ARCADE + 2.6,
					row + _random.randf_range(-4.0, 4.0)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = Look._dot(0.7, true)
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, Transform3D(Basis(), places[i]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("glow", true)
	var mat: StandardMaterial3D = multi.mesh.surface_get_material(0).duplicate()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("ff9a3a") * 1.6
	node.material_override = mat
	add_child(node)
