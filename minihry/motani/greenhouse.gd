class_name RollGreenhouse
extends Node3D
## Výstava zahrádkářů ve skleníku: bílé žebroví, za sklem zahrada, uvnitř rajčata, dýně a jiné plodiny.

const WIDE := 9.4
const EAVES := 4.6
const RIDGE := 8.2
const BACK := -6.4
const FRONT := 9.0


func _init() -> void:
	_environment()
	_ground()
	_frame()
	_plants()
	_flags()


func _environment() -> void:
	var colors := ProceduralSkyMaterial.new()
	colors.sky_top_color = Color("4f9fd8")
	colors.sky_horizon_color = Color("e4efd2")
	colors.ground_horizon_color = Color("dfeac4")
	colors.ground_bottom_color = Color("9fc07a")
	var sky := Sky.new()
	sky.sky_material = colors
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e2efcf")
	env.ambient_light_energy = 0.52
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Look._finish(env)
	env.glow_intensity = 0.3
	Look._add_environment(self, env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe9b8")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.directional_shadow_max_distance = 40.0
	sun.look_at_from_position(Vector3(-0.55, 0.9, 0.65), Vector3.ZERO)
	add_child(sun)


func _ground() -> void:
	Look.plate(self, "cihly", Vector2(WIDE * 2.0, FRONT - BACK), 0.5, Color(0.82, 0.62, 0.50)).position = Vector3(0, 0, (FRONT + BACK) / 2.0)
	Look.plate(self, "trava", Vector2(90, 60), 0.3, Color(1.1, 1.2, 0.75)).position = Vector3(0, -0.03, -28)
	# Vyvýšené záhony u zadní stěny.
	for x: float in [-6.2, 6.2]:
		_block(Vector3(x, 0.3, BACK + 0.9), Vector3(5.6, 0.6, 1.3), Look.world_surface("drevo", 0.9, Color(0.78, 0.54, 0.34)))
		_block(Vector3(x, 0.58, BACK + 0.9), Vector3(5.4, 0.1, 1.1), Look.world_surface("omitka", 1.6, Color(0.36, 0.22, 0.14)))


func _block(at: Vector3, size: Vector3, surface: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = surface
	node.position = at
	add_child(node)


static func _roof(x: float) -> float:
	return lerpf(RIDGE, EAVES, absf(x) / WIDE)


func _frame() -> void:
	var bars := Tubes.new(Shapes.material(Color("f4f6ea")))
	for z: float in [BACK, -2.6, 1.2]:
		var thick := 0.11 if z == BACK else 0.09
		bars.line(PackedVector3Array([Vector3(-WIDE, 0, z), Vector3(-WIDE, EAVES, z), Vector3(0, RIDGE, z), Vector3(WIDE, EAVES, z), Vector3(WIDE, 0, z)]), thick)
	for i in range(-6, 7):
		var x := i * WIDE / 7.0
		bars.add(Vector3(x, 0, BACK), Vector3(x, _roof(x), BACK), 0.05)
		bars.add(Vector3(x, _roof(x), BACK), Vector3(x, _roof(x), 4.0), 0.045)
	for y: float in [0.75, 2.4, EAVES]:
		bars.add(Vector3(-WIDE, y, BACK), Vector3(WIDE, y, BACK), 0.06)
		for k: float in [-1.0, 1.0]:
			bars.add(Vector3(k * WIDE, y, BACK), Vector3(k * WIDE, y, 6.0), 0.06)
	bars.finish()
	add_child(bars)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.86, 1.0, 0.94, 0.16)
	glass.roughness = 0.08
	var pane := MeshInstance3D.new()
	pane.mesh = Shapes.box(Vector3(WIDE * 2.0, RIDGE, 0.02))
	pane.material_override = glass
	pane.position = Vector3(0, RIDGE / 2.0, BACK - 0.1)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)


func _plants() -> void:
	for i in 4:
		Look.add(self, "motani_rajce" if i % 2 == 0 else "konopi", Vector3(-8.2 + 1.35 * i, 0.6, BACK + 0.9), i * 1.3, 0.95 if i % 2 == 0 else 1.75)
		Look.add(self, "motani_rajce" if i % 2 == 0 else "konopi", Vector3(8.2 - 1.35 * i, 0.6, BACK + 0.9), i * 1.7, 0.95 if i % 2 == 0 else 1.75)
	Look.add(self, "motani_dyne", Vector3(-6.9, 0, -2.9), 0.35, 1.25)
	Look.add(self, "motani_dyne", Vector3(6.9, 0, -2.9), -0.35, 1.0)
	Look.add(self, "trpaslik", Vector3(7.9, 0, -1.4), -0.5, 1.0)
	for spec: Array in [["strom", -9.0, -15.0, 3.4], ["strom", -2.6, -18.0, 3.8], ["strom", 4.6, -16.0, 3.2], ["strom", 11.0, -17.0, 3.7]]:
		Look.shadowless(Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[1], spec[3]))
	for i in 12:
		Look.shadowless(Look.add(self, "ker", Vector3(-22.0 + i * 4.0, 0, -12.0 - i % 3), i, 2.2 + 0.4 * (i % 2)))


## Vlaječky přes celou šířku.
func _flags() -> void:
	var tints := [Color("e8483a"), Color("ffc93c"), Color("4aa84e"), Color("fff6e2"), Color("f08a2c")]
	var rope := Tubes.new(Shapes.material(Color("f4f0e0")))
	var last := Vector3.ZERO
	for i in 25:
		var t := i / 24.0
		var at := Vector3(lerpf(-WIDE, WIDE, t), 5.9 - 1.1 * absf(sin(t * PI * 3.0)), -3.4)
		if i > 0:
			rope.add(last, at, 0.02)
			var flag := PrismMesh.new()
			flag.size = Vector3(0.44, 0.52, 0.03)
			Look.shadowless(Shapes.add(self, flag, tints[i % 5], (at + last) / 2.0 + Vector3(0, -0.27, 0), Vector3(0, 0, PI)))
		last = at
	rope.finish()
	add_child(rope)
