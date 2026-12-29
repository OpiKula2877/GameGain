class_name CarpBathroom
extends Node3D
## Koupelna v paneláku někdy před Štědrým dnem: kachličky, karma, pára a voda, která už nikam neodtéká.

const DEEP := 0.36
## Kachny na podlaze: x, z, velikost, natočení.
const DUCKS := [[-1.2, 3.5, 0.62, 0.5], [1.5, 2.9, 0.44, -0.7], [-4.7, 3.7, 0.5, 0.9], [4.6, 3.6, 0.7, -0.4], [0.25, 1.4, 0.36, 0.1], [7.2, 2.6, 0.4, -0.9], [-7.3, 2.4, 0.46, 0.7]]

var _water: ShaderMaterial
var _pool: MeshInstance3D
var _ducks: Array[Node3D] = []
var _flood := -1.0
var _goal := 0.0
var _time := 0.0


func _init() -> void:
	Look.add_indoor(self, Color("eafaf2"), 0.62)
	_room()
	_furniture()
	_lights()
	for spec: Array in DUCKS:
		_ducks.append(Look.add(self, "kachna", Vector3(spec[0], 0, spec[1]), spec[3], spec[2]))
	var plane := PlaneMesh.new()
	plane.size = Vector2(26, 16)
	_water = _shader("potopa")
	_pool = MeshInstance3D.new()
	_pool.mesh = plane
	_pool.material_override = _water
	_pool.position.z = 3.0
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	for x: float in [-3.4, 3.4]:
		var steam := Look.smoke(1.5, 14, 4.5, Color(1, 1, 1, 0.13))
		steam.position = Vector3(x, 1.3, -0.5)
		add_child(steam)


static func _shader(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://minihry/kapr/%s.gdshader" % name)
	if name != "kachlicky":
		m.set_shader_parameter("waves", Look.texture("omitka", "normal"))
	return m


func _room() -> void:
	var floor_tiles := _shader("kachlicky")
	floor_tiles.set_shader_parameter("color_a", Color("f2a6a0"))
	floor_tiles.set_shader_parameter("color_b", Color("fbeedd"))
	floor_tiles.set_shader_parameter("tile", 0.9)
	_slab(Vector3(0, -0.5, 2), Vector3(30, 1, 18), floor_tiles)
	var wall := _shader("kachlicky")
	wall.set_shader_parameter("color_a", Color("a9dcc8"))
	wall.set_shader_parameter("color_b", Color("bfe8d6"))
	wall.set_shader_parameter("band", 3.4)
	_slab(Vector3(0, 1.75, -3.5), Vector3(30, 3.7, 0.6), wall)
	_slab(Vector3(0, 6.8, -3.6), Vector3(30, 6.4, 0.6), Shapes.material(Color("f6dfa8")))


func _slab(at: Vector3, size: Vector3, surface: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = surface
	node.position = at
	add_child(node)


func _furniture() -> void:
	Look.tint(Look.add(self, "kapr_okno", Vector3(0, 5.3, -3.2), 0.0, 1.05), "okno_mlecne", Color("cfe9f2"), 0.35)
	Look.add(self, "kapr_karma", Vector3(-6.6, 3.4, -3.2), 0.0, 1.15)
	Look.add(self, "kapr_umyvadlo", Vector3(7.0, 0, -3.15), 0.0, 1.3)
	Look.add(self, "pracka", Vector3(-7.7, 0, -2.3), 0.25, 1.35)
	var pipe := Tubes.new(load("res://herna/look.gd").surface("kov", _copper()))
	pipe.line(PackedVector3Array([Vector3(-6.25, 2.75, -3.1), Vector3(-6.25, 2.45, -3.1), Vector3(6.4, 2.45, -3.1)]), 0.06)
	pipe.line(PackedVector3Array([Vector3(-6.95, 2.75, -3.1), Vector3(-6.95, 2.25, -3.1), Vector3(6.4, 2.25, -3.1)]), 0.06)
	pipe.finish()
	add_child(pipe)


static func _copper() -> StandardMaterial3D:
	var m := Shapes.material(Color("e08a4e"))
	m.metallic = 1.0
	m.roughness = 0.35
	return m


func _lights() -> void:
	var sun := SpotLight3D.new()
	sun.light_color = Color("fff3dc")
	sun.light_energy = 2.7
	sun.spot_range = 30.0
	sun.spot_angle = 46.0
	sun.spot_attenuation = 0.4
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	sun.look_at_from_position(Vector3(-3.5, 10.5, 9.0), Vector3(0.2, 0.6, 0))
	add_child(sun)
	var glow := OmniLight3D.new()
	glow.light_color = Color("d8fff0")
	glow.light_energy = 1.1
	glow.omni_range = 9.0
	glow.position = Vector3(0, 5.2, -1.4)
	add_child(glow)


## amount 0 až 1, první hodnota platí hned.
func flood(amount: float) -> void:
	_goal = amount
	if _flood < 0.0:
		_flood = amount


func _process(delta: float) -> void:
	_time += delta
	_flood = Smooth.num(maxf(_flood, 0.0), _goal, 1.5, delta)
	_water.set_shader_parameter("amount", _flood)
	var level := lerpf(0.02, DEEP, _flood)
	_pool.position.y = level
	for i in _ducks.size():
		var duck := _ducks[i]
		var spec: Array = DUCKS[i]
		var afloat := smoothstep(0.35, 0.8, _flood)
		duck.position.y = maxf(0.0, level - 0.12 * spec[2]) * afloat + 0.03 * sin(_time * 2.2 + i) * afloat
		duck.position.x = spec[0] + 0.35 * sin(_time * 0.35 + i * 2.0) * afloat
		duck.rotation = Vector3(0.08 * sin(_time * 1.9 + i), spec[3] + 0.5 * sin(_time * 0.3 + i) * afloat, 0.1 * sin(_time * 2.3 + i * 3.0)) \
				* Vector3(afloat, 1, afloat)
