class_name Ground
extends Node3D
## Povrch kopce a krajiny: jedna síť s texturami a trsy trávy.

const NEAR := 13.0
const FAR := 95.0
const TUFTS := 24000

static var _bumps: FastNoiseLite


## Výška povrchu i s nerovnostmi. Cesta zůstává rovná.
static func height(angle: float, r: float) -> float:
	if _bumps == null:
		_bumps = FastNoiseLite.new()
		_bumps.seed = 5
		_bumps.frequency = 0.55
		_bumps.fractal_octaves = 3
	var x := cos(angle) * r
	var z := sin(angle) * r
	var off := smoothstep(0.85, 1.35, HillGeometry.path_distance(angle, r) if r < NEAR else 9.0)
	var bump := _bumps.get_noise_2d(x, z) * 0.34 * off
	var hills := smoothstep(42.0, 85.0, r) * (7.0 + 9.0 * _bumps.get_noise_2d(x * 0.05, z * 0.05 + 40.0))
	# Posunutím poloměru se útes zvlní, místo aby byl hladký jako patro dortu.
	var cliff := (_bumps.get_noise_2d(x * 0.9 + 70.0, z * 0.9) + 0.6 * _bumps.get_noise_2d(x * 2.6, z * 2.6 + 30.0)) * 0.75
	return HillGeometry.height_at(angle, r + cliff * off) + bump + hills


## Převýšení na metr v nejstrmějším směru.
static func slope(angle: float, r: float) -> float:
	const STEP := 0.12
	var h := height(angle, r)
	var most := 0.0
	for d: Vector2 in [Vector2(STEP, 0), Vector2(-STEP, 0), Vector2(0, STEP), Vector2(0, -STEP)]:
		most = maxf(most, absf(height(angle + d.y / maxf(r, 0.5), r + d.x) - h) / STEP)
	return most


func _init(random: RandomNumberGenerator) -> void:
	add_child(_terrain())
	add_child(_grass(random))


func _terrain() -> MeshInstance3D:
	const SEGMENTS := 300
	var radii := PackedFloat32Array()
	for i in 171:
		radii.append(NEAR * i / 170.0)
	while radii[-1] < FAR:
		radii.append(radii[-1] * 1.045)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in radii:
		for seg in SEGMENTS + 1:
			var a := TAU * (seg % SEGMENTS) / SEGMENTS
			var d := HillGeometry.path_distance(a, r) if r < HillGeometry.R_BOTTOM + 0.9 else 2.0
			st.set_color(Color(clampf(d / 2.0, 0.0, 1.0), clampf(HillGeometry.height_at(a, r) / 8.0, 0, 1), 0))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a) * r, height(a, r), sin(a) * r))
	for ring in radii.size() - 1:
		for seg in SEGMENTS:
			var i := ring * (SEGMENTS + 1) + seg
			var j := i + SEGMENTS + 1
			for k: int in [i, j, i + 1, i + 1, j, j + 1]:
				st.add_index(k)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/teren.gdshader")
	for pair: Array in [["grass", "trava"], ["rock", "skala"], ["path", "cesta"]]:
		mat.set_shader_parameter(pair[0], Look.texture(pair[1], "barva"))
		mat.set_shader_parameter(pair[0] + "_n", Look.texture(pair[1], "normal"))
		mat.set_shader_parameter(pair[0] + "_o", Look.texture(pair[1], "orm"))
	mat.set_shader_parameter("large", Look.texture("omitka", "barva"))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	return m


func _grass(random: RandomNumberGenerator) -> MultiMeshInstance3D:
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var tries := 0
	while places.size() < TUFTS and tries < TUFTS * 4:
		tries += 1
		var a := random.randf() * TAU
		var r := sqrt(random.randf()) * 27.0
		if r < HillGeometry.R_BOTTOM + 1.0 and HillGeometry.path_distance(a, r) < 0.86:
			continue
		var h := height(a, r)
		if slope(a, r) > 0.75:
			continue
		var size := random.randf_range(0.6, 1.25)
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * random.randf_range(0.8, 1.3), size))
		places.append(Transform3D(turn, Vector3(cos(a) * r, h - 0.02, sin(a) * r)))
		var warm := random.randf()
		tints.append(Color(0.8 + 0.5 * warm, 0.85 + 0.25 * warm, 0.8 + 0.2 * h / 8.0) * random.randf_range(0.75, 1.1))
	return tufts(places, tints, random)


## Trsy trávy na daných místech.
static func tufts(places: Array[Transform3D], tints: Array[Color], random: RandomNumberGenerator) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = _tuft(random)
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
		multi.set_instance_custom_data(i, tints[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/trava.gdshader")
	node.material_override = mat
	return node


## Rovná louka. free(x, z) řekne, kde tráva smí růst.
static func meadow(area: Rect2, count: int, free: Callable, random: RandomNumberGenerator) -> MultiMeshInstance3D:
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in count:
		var x := random.randf_range(area.position.x, area.end.x)
		var z := random.randf_range(area.position.y, area.end.y)
		if not free.call(x, z):
			continue
		var size := random.randf_range(0.6, 1.3)
		places.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, 0, z)))
		var warm := random.randf()
		tints.append(Color(0.8 + 0.5 * warm, 0.85 + 0.25 * warm, 0.85) * random.randf_range(0.75, 1.1))
	return tufts(places, tints, random)


## Trs ze sedmi zahnutých stébel.
static func _tuft(random: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for blade in 7:
		var a := random.randf() * TAU
		var foot := Vector3(cos(a), 0, sin(a)) * random.randf_range(0.0, 0.08)
		var lean := Vector3(cos(a), 0, sin(a)) * random.randf_range(0.04, 0.13)
		var tall := random.randf_range(0.13, 0.27)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.011
		for k in 4:
			var t := k / 3.0
			var p := foot + lean * t * t + Vector3.UP * tall * t
			for s: float in [-1.0, 1.0]:
				st.set_uv(Vector2(s, t))
				st.set_normal(Vector3.UP)
				st.add_vertex(p + side * s * (1.0 - t * 0.92))
		for k in 3:
			for q: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(index + k * 2 + q)
		index += 8
	return st.commit()
