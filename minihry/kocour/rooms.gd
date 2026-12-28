class_name KocourRooms
extends Node3D
## Byt shora: podlahy, zdi podle KocourFlat, nábytek a světla. Umí zhasnout a zase rozsvítit.

const WALL := 0.7
const PAWN_WINDOWS: Array[Vector3] = [Vector3(-3.1, 0.5, -4.4), Vector3(-1.85, 0.5, -4.4), Vector3(1.85, 0.5, -4.4), Vector3(3.7, 0.5, -4.4)]
const LAMP_COLORS: Array[Color] = [Color("a8e4ff"), Color("6f9dff"), Color("ffab5e")]
const DAY := {ambient = 0.62, ceiling = 9.0, moon = 0.0}
const NIGHT := {ambient = 0.36, ceiling = 0.0, moon = 2.6}

var _env: Environment
var _ceiling: SpotLight3D
var _moon: SpotLight3D
var _glows: Array[OmniLight3D] = []
var _pools: Array[MeshInstance3D] = []
## 1 svítí se, 0 tma.
var _light := 1.0
var _age := 0.0


func _init() -> void:
	_floors()
	_walls()
	_furniture()


func light(scene: SceneScreen) -> void:
	Look.add_indoor(self, Color("a9add6"), DAY.ambient)
	_env = (get_child(-1) as WorldEnvironment).environment
	_ceiling = scene.spot(Vector3(0, 13, 7), Vector3.ZERO, Color("ffe6c4"), DAY.ceiling, 44.0)
	_moon = scene.spot(Vector3(-6, 14, 5), Vector3(0.5, 0, 0), Color("a8b4ec"), NIGHT.moon, 44.0)
	# Sousedi v oknech.
	for x: float in [-2.45, 2.75]:
		scene.lamp(Vector3(x, 1.75, -4.15), Color("ffd9a8"), 1.6, 2.0)
	var heights: Array[float] = [1.0, 1.0, 0.75]
	for i in KocourFlat.LAMPS.size():
		var l := KocourFlat.LAMPS[i]
		_glows.append(scene.lamp(Vector3(l.x, heights[i], l.y), LAMP_COLORS[i], 2.4, 2.6))
		_pools.append(_pool(l, LAMP_COLORS[i]))


## Stropní světlo: true rozsvítí, false zhasne. Hned při stavbě, jinak plynule.
func set_lights(on: bool, delta: float) -> void:
	_age += delta
	_light = move_toward(_light, float(on), delta * 3.5) if delta > 0.0 else float(on)
	_env.ambient_light_energy = lerpf(NIGHT.ambient, DAY.ambient, _light)
	_ceiling.light_energy = DAY.ceiling * _light
	_ceiling.visible = _light > 0.01
	_moon.light_energy = NIGHT.moon * (1.0 - _light)
	_moon.visible = _light < 0.99
	for i in _glows.size():
		# Televize bliká.
		var power := 0.8 + 0.2 * sin(_age * 9.0) * sin(_age * 2.3) if i == 1 else 1.0
		_glows[i].light_energy = 2.6 * power * (1.0 - 0.5 * _light)
		(_pools[i].material_override as StandardMaterial3D).albedo_color.a = 0.55 * power * (1.0 - 0.75 * _light)


## Kruh světla na zemi. Jeho okraj je přesně hranice, za kterou je myš vidět.
func _pool(l: Vector3, color: Color) -> MeshInstance3D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 0.95, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = fade
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.albedo_texture = t
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * l.z * 2.0
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = m
	node.position = Vector3(l.x, 0.035, l.y)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _floors() -> void:
	Look.plate(self, "beton", Vector2(60, 40), 0.3, Color(0.17, 0.14, 0.26)).position.y = -0.5
	_floor("dlazba", Rect2(-7.2, -3.8, 4.6, 3.9), 0.55, Color(1.0, 0.86, 0.66))
	_floor("dlazba", Rect2(-7.2, 0.1, 4.6, 3.7), 0.8, Color(0.70, 0.86, 0.88))
	_floor("drevo", Rect2(-2.6, -3.8, 5.2, 7.6), 0.42, Color(0.86, 0.60, 0.42))
	_floor("vlna", Rect2(2.6, -3.8, 4.6, 7.6), 0.8, Color(0.74, 0.58, 0.76))
	_floor("vlna", Rect2(-1.7, -1.45, 3.4, 2.0), 0.9, Color(0.84, 0.36, 0.34), 0.012)
	_floor("vlna", Rect2(-1.55, -1.3, 3.1, 1.7), 0.9, Color(0.98, 0.76, 0.46), 0.018)
	_floor("latka", Rect2(-6.3, 1.95, 1.5, 0.8), 1.2, Color(0.98, 0.52, 0.60), 0.014)


func _floor(texture: String, r: Rect2, repeat: float, tint: Color, height := 0.0) -> void:
	var middle := r.get_center()
	Look.plate(self, texture, r.size, repeat, tint).position = Vector3(middle.x, height, middle.y)


func _walls() -> void:
	var plaster := Look.world_surface("omitka", 0.9, Color(0.98, 0.86, 0.68))
	var wood := Look.world_surface("drevo", 0.5, Color(0.62, 0.40, 0.27))
	for r in KocourFlat.WALLS:
		_wall(r, WALL, plaster, wood)
	for i in KocourFlat.WALL_HOLES.size():
		var at := KocourFlat.WALL_HOLES[i]
		_hole(at, KocourFlat.PLUGS[i].size.y > KocourFlat.PLUGS[i].size.x, wood)
	var half := KocourFlat.HALF
	for side: float in [-1.0, 1.0]:
		var from := -half.y
		for hole: Vector2 in KocourFlat.HOLES:
			if signf(hole.x) == side:
				_wall(_outer(side, from, hole.y - 0.25), WALL, plaster, wood)
				_hole(Vector2(side * (half.x + 0.1), hole.y), true, wood)
				Shapes.add(self, Shapes.box(Vector3(0.05, WALL, 0.5)), Color("08060f"), Vector3(side * (half.x + 0.23), WALL / 2.0, hole.y))
				from = hole.y + 0.25
		_wall(_outer(side, from, half.y), WALL, plaster, wood)
	_wall(Rect2(-half.x - 0.2, half.y, half.x * 2.0 + 0.4, 0.2), 0.16, plaster, wood)
	Look.add(self, "kocour_stena", Vector3(0, 0, -half.y))


static func _outer(side: float, from: float, to: float) -> Rect2:
	return Rect2(KocourFlat.HALF.x if side > 0.0 else -KocourFlat.HALF.x - 0.2, from, 0.2, to - from)


func _wall(r: Rect2, height: float, plaster: Material, wood: Material) -> void:
	var middle := r.get_center()
	_box(Vector3(r.size.x, height, r.size.y), Vector3(middle.x, height / 2.0, middle.y), plaster)
	_box(Vector3(r.size.x + 0.05, 0.06, r.size.y + 0.05), Vector3(middle.x, height + 0.03, middle.y), wood)
	_box(Vector3(r.size.x + 0.03, 0.09, r.size.y + 0.03), Vector3(middle.x, 0.045, middle.y), wood)


func _hole(at: Vector2, along_y: bool, wood: Material) -> void:
	Look.add(self, "kocour_dira", Vector3(at.x, 0, at.y), PI / 2.0 if along_y else 0.0)
	_box(Vector3(0.25, 0.06, 0.55) if along_y else Vector3(0.55, 0.06, 0.25), Vector3(at.x, WALL + 0.03, at.y), wood)


func _box(size: Vector3, pos: Vector3, surface: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes.box(size)
	mesh.material_override = surface
	mesh.position = pos
	add_child(mesh)


func _furniture() -> void:
	var solid: Array = [["kocour_linka", 0.0], ["kocour_lednice", 0.0], ["pracka", 0.0], ["kocour_vana", 0.0], ["kocour_televize", 0.0],
			["kocour_skrin", 0.0], ["kocour_komoda", -PI / 2.0]]
	for i in solid.size():
		var middle := KocourFlat.SOLID[i].get_center()
		Look.add(self, solid[i][0], Vector3(middle.x, 0, middle.y), solid[i][1], 0.88 if solid[i][0] == "pracka" else 1.0)
	var low := [["gauc", PI, 1.52], ["kocour_stolek", 0.0, 1.0], ["kocour_stul", 0.0, 1.0], ["kocour_postel", 0.0, 1.0]]
	for i in low.size():
		var middle := KocourFlat.LOW[i].get_center()
		Look.add(self, low[i][0], Vector3(middle.x, 0, middle.y), low[i][1], low[i][2])
	Look.add(self, "kocour_lampicka", Vector3(KocourFlat.HALF.x, 0.95, 0.4), -PI / 2.0, 1.3)
