class_name HolubiRoof
extends Node3D
## Střecha činžáku v zapadajícím slunci: tašky, komín, holubník a překlápěcí počítadlo na lávce.

const RIDGE := Vector3(0, 3.95, -4.1)
const EAVE := Vector3(0, 0.55, 0)
const WALK := 0.45
const BOARD := Vector3(0, WALK, 1.0)
const BOARD_SIZE := 1.2
## Holubi si nesedají blíž než na tolik, pokud je kam.
const SPACE := 0.66

var _digits: Array[Label3D] = []
var _board: Node3D


func _init() -> void:
	_sky()
	_town()
	_house()
	_board = Look.add(self, "holubi_pocitadlo", BOARD, 0.0, BOARD_SIZE)
	for side: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.font = load("res://ui/pisma/Bungee-Regular.ttf")
		l.font_size = 160
		l.pixel_size = 0.0052
		l.outline_size = 0
		l.modulate = Color("ffe9b8")
		l.position = Vector3(side * 0.45, 0.79, 0.105)
		_board.add_child(l)
		_digits.append(l)


func _sky() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://herna/shadery/obloha.gdshader")
	look.set_shader_parameter("clouds", Look.texture("omitka", "barva"))
	for spec: Array in [["top", "1f7f96"], ["middle", "7fbfae"], ["low", "f2a052"], ["glow", "ff9a3c"], ["ground", "a8684a"]]:
		look.set_shader_parameter(spec[0], Color(spec[1]))
	look.set_shader_parameter("sun_dir", Vector3(0.85, 0.12, -0.5))
	var sky := Sky.new()
	sky.sky_material = look
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffdcb4")
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("e8a066")
	env.fog_depth_begin = 20.0
	env.fog_depth_end = 75.0
	env.fog_density = 0.7
	env.fog_sky_affect = 0.0
	Look._finish(env)
	env.glow_intensity = 0.4
	Look._add_environment(self, env)
	for spec: Array in [[Vector3(-0.7, 0.62, 0.75), "ffcf8f", 1.7, true], [Vector3(0.3, 0.35, -0.9), "ff9a4a", 0.8, false]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = Color(spec[1])
		sun.light_energy = spec[2]
		sun.shadow_enabled = spec[3]
		sun.shadow_blur = 1.3
		sun.directional_shadow_max_distance = 32.0
		sun.look_at_from_position(spec[0], Vector3.ZERO)
		add_child(sun)


## Okolní domy v oparu, vidět jsou jen jejich horní patra.
func _town() -> void:
	for spec: Array in [[-13.5, -9.0, -21.0, 0.2, 1.1], [12.5, -8.0, -24.0, -0.15, 1.2], [-1.0, -9.5, -34.0, 0.0, 1.35], [-24.0, -8.0, -34.0, 0.3, 1.3], [24.0, -10.0, -30.0, -0.3, 1.3]]:
		var block := Look.add(self, "panelak_velky", Vector3(spec[0], spec[1], spec[2]), spec[3], spec[4])
		Look.tint(block, "okno_svit", Color("ffc45e"), 0.8)
		Look.shadowless(block)
	# Sousední střechy o patro níž, ať pod okrajem lávky není prázdno.
	for spec: Array in [[-14.6, -2.6, -3.5, 0.05], [14.6, -3.2, -4.5, -0.05], [-15.5, -4.6, 3.0, 0.0], [15.5, -5.2, 2.0, 0.0]]:
		var house := Look.add(self, "holubi_strecha", Vector3(spec[0], spec[1], spec[2]), spec[3])
		Look.shadowless(house)
	Look.add(self, "holubi_komin", Vector3(-10.4, -0.2, -6.2), -0.1, 1.0)
	Look.add(self, "holubi_komin", Vector3(11.6, -0.9, -6.9), 0.1, 1.1)


func _house() -> void:
	Look.add(self, "holubi_strecha", EAVE)
	Look.add(self, "holubi_lavka", Vector3(0, WALK, 1.2))
	var wall := Shapes.add(self, Shapes.box(Vector3(13.2, 5.0, 1.7)), Color.WHITE, Vector3(0, WALK - 2.85, 1.0))
	wall.material_override = Look.world_surface("omitka", 0.6, Color(1.0, 0.82, 0.55))
	var ledge := Shapes.add(self, Shapes.box(Vector3(13.4, 0.22, 2.1)), Color.WHITE, Vector3(0, WALK - 0.5, 1.05))
	ledge.material_override = Look.world_surface("beton", 0.6, Color(1.0, 0.92, 0.76))
	Look.add(self, "holubi_komin", Vector3(-4.6, 2.55, -3.9), 0.12, 1.15)
	Look.add(self, "holubi_holubnik", Vector3(4.5, 3.0, -4.6), -0.16, 1.0)
	Look.add(self, "satelit", Vector3(-1.9, 3.95, -4.3), 0.3, 1.0)
	var smoke := Look.smoke(0.45, 12, 3.4, Color(1.0, 0.9, 0.78, 0.3))
	smoke.position = Vector3(-4.2, 5.75, -3.9)
	add_child(smoke)


## Místo na svahu: v = 0 je okap, 1 hřeben.
static func on_slope(x: float, v: float) -> Vector3:
	var at := EAVE.lerp(RIDGE, v)
	return Vector3(x, at.y + (0.12 if v < 1.0 else 0.27), at.z)


## Náhodná místa pro hejno, žádné za překážkou z pohledu od eye.
static func seats(count: int, random: RandomNumberGenerator, eye: Vector3, obstacles: Array[AABB]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var space := SPACE
	var tries := 0
	while out.size() < count:
		tries += 1
		if tries > 300:
			tries = 0
			space *= 0.94
		var v := random.randf_range(0.05, 1.12)
		var at := on_slope(random.randf_range(-6.0, 6.0), 1.0 if v > 0.97 else v)
		if out.any(func(other: Vector3) -> bool: return other.distance_to(at) < space):
			continue
		if obstacles.any(func(box: AABB) -> bool: return box.intersects_segment(eye, at + Vector3(0, 0.2, 0)) != null):
			continue
		out.append(at)
	return out


## Číslo na počítadle, záporné ho vyprázdní.
func show_count(count: int) -> void:
	var text := "" if count < 0 else "%02d" % count
	if text == board_text():
		return
	for i in 2:
		_digits[i].text = text.substr(i, 1)


func board_text() -> String:
	return _digits[0].text + _digits[1].text


func ding() -> void:
	var t := create_tween()
	t.tween_property(_board, "scale", Vector3.ONE * BOARD_SIZE * 1.1, 0.07)
	t.tween_property(_board, "scale", Vector3.ONE * BOARD_SIZE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func bell() -> Vector3:
	return BOARD + Vector3(0, 1.5, 0.1) * BOARD_SIZE
