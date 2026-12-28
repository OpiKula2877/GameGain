class_name EstateTower
extends Node3D
## Hlavní panelák: krámy v pasáži, okna a střecha. Lešení má vlastní EstateScaffold.

const X := -0.4
const WIDTH := 20.4
const DEPTH := 7.5
const SHOPS := [["zastavarna", -5.9, "ZASTAVÁRNA", "ff2f95"], ["vecerka", -1.9, "VEČERKA", "18d4f0"], ["bar", 2.1, "U KAPRA", "ff9a18"]]

## Neonové nápisy a šipky, o jejich blikání se stará EstateLife.
var neons: Array[Node3D] = []
var _points: PackedVector3Array


func _init(points: PackedVector3Array) -> void:
	_points = points
	Look.add(self, "panelak_velky", Vector3(X, EstateGeometry.Y_ARCADE, EstateGeometry.Z_WALL))
	add_child(_windows())
	_build_shops()
	add_child(EstateScaffold.new(points))
	_build_roof()


# --- Okna ---

## Středy oken v čele: sloupec 0 až 12, řada 0 až 3 odspodu.
static func window(column: int, row: int) -> Vector3:
	return Vector3(X - 9.0 + 1.5 * column, EstateGeometry.Y_ARCADE + 2.8 + 1.1 * row, EstateGeometry.Z_WALL)


func _windows() -> MultiMeshInstance3D:
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var places: Array[Transform3D] = []
	for c in 13:
		for r in 4:
			places.append(Transform3D(Basis(), window(c, r) + Vector3(0, 0, -0.14)))
	for side: float in [-1.0, 1.0]:
		for y: float in [1.6, 3.7, 5.8]:
			for h: float in [0.95, 2.8, 3.9, 5.0, 6.1]:
				places.append(Transform3D(Basis(Vector3.UP, side * PI / 2),
						Vector3(X + side * 10.06, EstateGeometry.Y_ARCADE + h, EstateGeometry.Z_WALL - y)))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 0.76)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = places.size()
	for i in places.size():
		var kind := 1.0 if random.randf() < 0.14 else (2.0 if i == 33 else 0.0)
		multi.set_instance_transform(i, places[i])
		multi.set_instance_custom_data(i, Color(random.randf(), 0.98 if kind > 0.0 else random.randf_range(0.35, 0.85), kind))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var mat := ShaderMaterial.new()
	mat.shader = load("res://herna/shadery/okna.gdshader")
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# --- Pasáž ---

func _build_shops() -> void:
	for shop: Array in SHOPS:
		var x: float = shop[1]
		var color := Color(shop[3])
		Look.add(self, shop[0], Vector3(x, EstateGeometry.Y_ARCADE, -3.9))
		neons.append(neon(shop[2], 0.46, color, Vector3(x, EstateGeometry.Y_ARCADE + 2.0, -2.82), 3.7))
		var glow := OmniLight3D.new()
		glow.light_color = color
		glow.light_energy = 1.9
		glow.omni_range = 4.2
		glow.omni_attenuation = 1.2
		glow.position = Vector3(x, EstateGeometry.Y_ARCADE + 1.7, -1.7)
		add_child(glow)
	var beer := Look.add(self, "neon_pivo", Vector3(3.55, EstateGeometry.Y_ARCADE + 2.62, -2.86), 0.0, 0.62)
	neons.append(beer)


## Svítící nápis na tmavé desce.
func neon(text: String, height: float, color: Color, pos: Vector3, widest := 99.0, board := true) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	var letters := TextMesh.new()
	letters.font = load("res://ui/pisma/Bungee-Regular.ttf")
	letters.text = text
	letters.font_size = 64
	letters.pixel_size = height / 46.0
	letters.depth = height * 0.16
	letters.curve_step = 3.0
	var wide := letters.get_aabb().size.x
	if wide > widest * 0.92:
		letters.pixel_size *= widest * 0.92 / wide
		wide = widest * 0.92
	var tube := StandardMaterial3D.new()
	tube.albedo_color = color.darkened(0.25)
	tube.emission_enabled = true
	tube.emission = color
	tube.emission_energy_multiplier = EstateLife.NEON
	letters.material = tube
	var front := MeshInstance3D.new()
	front.name = "Pismena"
	front.mesh = letters
	front.position.z = 0.09
	node.add_child(front)
	if board:
		var plate := BoxMesh.new()
		plate.size = Vector3(wide + height * 0.8, height * 1.45, 0.09)
		var back := MeshInstance3D.new()
		back.mesh = plate
		back.material_override = Look.world_surface("kov", 0.8, Color("2a1740"))
		node.add_child(back)
	add_child(node)
	return node


# --- Střecha ---

func _build_roof() -> void:
	var y := EstateGeometry.Y_ROOF
	var tar := Look.plate(self, "asfalt", Vector2(WIDTH - 0.3, DEPTH - 0.3), 0.5, Color("8a7f9c"))
	tar.position = Vector3(X, y + 0.012, EstateGeometry.Z_WALL - DEPTH / 2.0)
	Look.add(self, "strojovna", Vector3(6.6, y, -11.6), -0.12)
	Look.add(self, "satelit", Vector3(-7.9, y, -8.8), 0.5, 1.25)
	Look.add(self, "satelit", Vector3(-9.3, y, -10.6), 0.2, 0.95)
	Look.add(self, "satelit", Vector3(8.7, y, -8.6), -0.45, 1.05)
	for p: Vector2 in [Vector2(-6.0, -12.6), Vector2(-4.6, -8.3), Vector2(4.7, -9.0)]:
		Look.add(self, "vetrak", Vector3(p.x, y, p.y), 0.0, 1.15)
	# Pódium z prken pod gaučem.
	var goal := _points[_points.size() - 1]
	var wood := Look.world_surface("drevo", 0.8, Color("c98d58"))
	var stage := BoxMesh.new()
	stage.size = Vector3(4.0, EstateGeometry.Y_GOAL - y, 3.1)
	var node := MeshInstance3D.new()
	node.mesh = stage
	node.material_override = wood
	node.position = Vector3(goal.x - 0.9, (EstateGeometry.Y_GOAL + y) / 2.0, goal.z - 0.7)
	add_child(node)
	_roof_sign(goal)
	_string_lights(goal)


## Obří neon na konstrukci za gaučem.
func _roof_sign(goal: Vector3) -> void:
	var y := EstateGeometry.Y_ROOF
	var z := goal.z - 3.9
	var colors := ["ff1f8f", "ff5a1a", "ffb010", "4fe01c", "12c8ff", "8a3dff"]
	var wide := 9.6
	var x := goal.x - 0.9 - wide / 2.0
	var letters: Array[Node3D] = []
	var room := wide
	for i in 6:
		letters.append(neon("HULIVA"[i], 2.0, Color(colors[i]), Vector3.ZERO, 99.0, false))
		room -= _width(letters[i])
	var at := x
	for l in letters:
		l.position = Vector3(at + _width(l) / 2.0, y + 3.5, z)
		at += _width(l) + room / 5.0
	neons.append_array(letters)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("4b3b63")
	steel.metallic = 0.4
	steel.roughness = 0.5
	var frame := Tubes.new(steel)
	for i in 7:
		var px := x - 0.15 + (wide + 0.3) * i / 6.0
		frame.add(Vector3(px, y, z - 0.12), Vector3(px, y + 4.65, z - 0.12), 0.045)
		frame.add(Vector3(px, y + 2.6, z - 0.12), Vector3(px, y, z - 1.1), 0.035)
	for h: float in [2.4, 3.5, 4.6]:
		frame.add(Vector3(x - 0.15, y + h, z - 0.12), Vector3(x + wide + 0.15, y + h, z - 0.12), 0.045)
	frame.finish()
	add_child(frame)


func _width(letter: Node3D) -> float:
	return (letter.get_node("Pismena") as MeshInstance3D).mesh.get_aabb().size.x


## Řetěz žároviček kolem gauče.
func _string_lights(goal: Vector3) -> void:
	var y := EstateGeometry.Y_GOAL
	var posts := [Vector3(goal.x - 3.1, y, goal.z + 0.6), Vector3(goal.x - 3.0, y, goal.z - 2.4),
			Vector3(goal.x + 1.2, y, goal.z - 2.4), Vector3(goal.x + 1.3, y, goal.z - 0.4)]
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("2a1f38")
	var wires := Tubes.new(dark)
	var bulbs: Array[Vector3] = []
	for i in posts.size():
		wires.add(posts[i] + Vector3(0, -0.3, 0), posts[i] + Vector3(0, 1.75, 0), 0.03)
		if i == 0:
			continue
		var a: Vector3 = posts[i - 1] + Vector3(0, 1.72, 0)
		var b: Vector3 = posts[i] + Vector3(0, 1.72, 0)
		var last := a
		for k in range(1, 13):
			var t := k / 12.0
			var p := a.lerp(b, t) + Vector3(0, -0.36 * sin(PI * t), 0)
			wires.add(last, p, 0.012)
			if k % 2 == 1:
				bulbs.append(p + Vector3(0, -0.07, 0))
			last = p
	wires.finish()
	wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wires)
	var colors := [Color("ffcf4a"), Color("ff5d8f"), Color("4fe0d9"), Color("ff8a3d")]
	for i in bulbs.size():
		var ball := SphereMesh.new()
		ball.radius = 0.065
		ball.height = 0.15
		ball.radial_segments = 12
		ball.rings = 6
		Shapes.add(self, ball, colors[i % 4], bulbs[i], Vector3.ZERO, 2.2)
