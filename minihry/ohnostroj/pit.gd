class_name OhnostrojPit
extends Node3D
## Hliniště za starou cihelnou na Silvestra: obří hodiny, kontejner na nepovedené rakety
## a prkno s pěti žárovkami. Hodiny po dvou vteřinách zhasnou a zůstane na nich jen zadaný čas.

const Logic := preload("res://minihry/ohnostroj/logic.gd")
const CLOCK := Vector3(0, -0.5, -2.5)
const FACE := 3.3
const BIN := Vector3(0, 0, -0.6)
## Místo, kde nepovedená raketa skončí.
const BANG := Vector3(0, 1.5, -0.45)
const OFF := Color("6d5c48")
const DIAL := 10.0

var _clock: Node3D
var _dial: Node3D
var _hand: Node3D
var _hand_time := 0.0
var _mark: Node3D
var _aim: Label3D
var _pips: Array[Node3D] = []
var _bin: Node3D
var _fire: Node3D
var _bulbs: Array[MeshInstance3D] = []
var _lamps: Array[int] = []
var _dark := -1


func _init() -> void:
	_environment()
	_ground()
	_build_clock()
	_bin = Look.add(self, "popelnice_kontejner", BIN, 0.0, 0.72)
	_build_fire()
	var plank := Shapes.add(self, Shapes.box(Vector3(2.7, 0.2, 0.16)), Color("7a4b26"), Vector3(0, 0.52, 1.75))
	plank.material_override = Look.world_surface("drevo", 1.0, Color(1.2, 0.95, 0.7))
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.box(Vector3(0.12, 0.44, 0.3)), Color("4a2d1a"), Vector3(side * 1.1, 0.22, 1.72))
	for i in Logic.ROUNDS:
		_bulbs.append(Shapes.add(self, Shapes.ball(0.17), OFF, Vector3((i - (Logic.ROUNDS - 1) / 2.0) * 0.54, 0.76, 1.77)))
	show_history([])


func _environment() -> void:
	var sky := Look.night_sky()
	for spec: Array in [["top", "03201f"], ["middle", "0b4a42"], ["low", "3c7a4c"], ["glow", "ffb84a"], ["ground", "3a2a14"]]:
		(sky.sky_material as ShaderMaterial).set_shader_parameter(spec[0], Color(spec[1]))
	(sky.sky_material as ShaderMaterial).set_shader_parameter("moon_dir", Vector3(0.42, 0.36, -0.94))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7fb8a0")
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Look._finish(env)
	env.glow_intensity = 0.7
	Look._add_environment(self, env)
	var key := DirectionalLight3D.new()
	key.light_color = Color("bfe6d0")
	key.light_energy = 0.5
	key.shadow_enabled = true
	key.shadow_blur = 1.4
	key.directional_shadow_max_distance = 40.0
	key.look_at_from_position(Vector3(-0.6, 0.85, 0.7), Vector3.ZERO)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("7fffc8")
	rim.light_energy = 0.45
	rim.look_at_from_position(Vector3(0.7, 0.4, -0.7), Vector3.ZERO)
	add_child(rim)


func _ground() -> void:
	Look.plate(self, "pisek", Vector2(90, 60), 0.35, Color(0.72, 0.52, 0.34)).position = Vector3(0, 0, -16)
	Look.add(self, "ohnostroj_cihelna", Vector3(-2.6, 0, -13.5), 0.1, 1.0)
	# Les za cihelnou, tmavší než obloha.
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = Shapes.cone(1.9, 0.05, 7.0)
	trees.instance_count = 70
	for i in 70:
		var tall := 0.85 + 0.3 * absf(sin(i * 2.7))
		trees.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, tall, 1)), Vector3((i - 34.5) * 1.15, 3.5 * tall - 0.3, -29.0 - 1.5 * sin(i * 1.9))))
	var forest := MultiMeshInstance3D.new()
	forest.multimesh = trees
	forest.material_override = Shapes.material(Color("0a2b22"))
	forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(forest)
	var clay := Look.world_surface("pisek", 0.5, Color(0.74, 0.44, 0.27))
	for spec: Array in [[-8.8, -6.0, 3.0, 2.3], [-11.4, -4.4, 2.6, 1.7], [8.6, -6.6, 3.3, 2.7], [11.6, -5.0, 2.8, 1.9], [3.9, -8.6, 2.4, 1.3]]:
		var pile := Shapes.add(self, Shapes.cone(spec[2], spec[2] * 0.12, spec[3]), Color.WHITE, Vector3(spec[0], spec[3] / 2.0 - 0.05, spec[1]))
		pile.material_override = clay
	for spec: Array in [["paleta", -5.0, -5.2, 1.5, 0.3], ["sud", 5.4, -4.9, 1.5, 0.0], ["sud", 6.3, -4.5, 1.5, 1.0], ["michacka", -7.2, -3.9, 1.5, 0.6]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])


func _build_clock() -> void:
	_clock = Node3D.new()
	_clock.position = CLOCK
	add_child(_clock)
	_dial = Look.add(_clock, "ohnostroj_hodiny")
	_hand = Look.add(_clock, "ohnostroj_rucicka", Vector3(0, FACE, 0.17))
	_mark = Node3D.new()
	_mark.position = Vector3(0, FACE, 0.14)
	_clock.add_child(_mark)
	Shapes.add(_mark, Shapes.box(Vector3(0.13, 0.42, 0.05)), Color("2f9e3c"), Vector3(0, 0.96, 0), Vector3.ZERO, 0.8)
	_aim = Label3D.new()
	_aim.font = load("res://ui/pisma/Bungee-Regular.ttf")
	_aim.font_size = 128
	_aim.outline_size = 0
	_aim.pixel_size = 0.0042
	_aim.modulate = Color("ffd45a")
	_aim.position = Vector3(0, FACE + 1.78, 0.11)
	Shapes.add(_clock, Shapes.box(Vector3(2.0, 0.66, 0.12)), Color("173a2c"), Vector3(0, FACE + 1.78, 0.03))
	_clock.add_child(_aim)
	for p in 2:
		var pip := Node3D.new()
		pip.position = Vector3(0, FACE, 0.2 + 0.03 * p)
		_clock.add_child(pip)
		Shapes.add(pip, Shapes.box(Vector3(0.1, 0.9, 0.05)), Ui.PLAYER[p], Vector3(0, 0.45, 0), Vector3.ZERO, 0.5)
		Shapes.add(pip, Shapes.ball(0.15), Ui.PLAYER[p], Vector3(0, 0.94, 0), Vector3.ZERO, 0.5)
		pip.visible = false
		_pips.append(pip)


func _build_fire() -> void:
	_fire = Node3D.new()
	_fire.position = BANG + Vector3(0, -0.6, 0.1)
	_fire.visible = false
	add_child(_fire)
	for puff: GPUParticles3D in [Look.smoke(0.85, 60, 0.8, Color(1.5, 0.42, 0.06, 0.9)), Look.smoke(0.8, 22, 2.2, Color(0.2, 0.19, 0.17, 0.45))]:
		var move: ParticleProcessMaterial = puff.process_material
		move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		move.emission_box_extents = Vector3(0.75, 0.05, 0.25)
		move.initial_velocity_min = 0.8
		move.initial_velocity_max = 1.7
		_fire.add_child(puff)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff8a2a")
	glow.light_energy = 1.5
	glow.omni_range = 5.0
	glow.light_specular = 0.0
	glow.position.y = 0.6
	_fire.add_child(glow)


# --- Hodiny ---

## Ručička běží, dokud hodiny svítí. Po zhasnutí na ciferníku zbude jen zadání.
func show_clock(view: Dictionary) -> void:
	var dark: bool = view.phase == "hori" and view.clock < 0.0
	_hand.visible = view.phase in ["drzeni", "hori"] and not dark
	_hand_time = maxf(0.0, view.clock)
	_hand.rotation.z = -TAU * _hand_time / DIAL
	_mark.rotation.z = -TAU * view.target / DIAL
	_aim.text = Logic.seconds(view.target)
	for p in 2:
		var at: float = view.released[p] if view.has("released") else -1.0
		_pips[p].visible = at >= 0.0
		_pips[p].rotation.z = -TAU * at / DIAL
	if int(dark) != _dark:
		_dark = int(dark)
		Look.tint(_dial, "okno_cifernik", Color("16241f") if dark else Color("ffeebd"), 0.05 if dark else 0.42)


func hand_shown() -> bool:
	return _hand.visible


func hand_time() -> float:
	return _hand_time


# --- Žárovky a kontejner ---

## Zelená žárovka za společný výbuch, červená za raketu v kontejneru.
func show_history(history: Array) -> void:
	var now: Array[int] = []
	for i in _bulbs.size():
		now.append(0 if i >= history.size() else (1 if history[i] else -1))
	if now == _lamps:
		return
	for i in _bulbs.size():
		_bulbs[i].material_override = Shapes.material([Color("f0281c"), OFF, Color("4fc82c")][now[i] + 1], 0.0 if now[i] == 0 else 0.9)
	_lamps = now


func lamps() -> Array[int]:
	return _lamps


## Na konci nepovedené partie kontejner hoří.
func burn(on: bool) -> void:
	_fire.visible = on


## Kontejner poskočí, když v něm bouchne raketa.
func kick() -> void:
	var t := create_tween()
	t.tween_property(_bin, "position:y", 0.55, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_bin, "rotation:z", 0.13, 0.1)
	t.tween_property(_bin, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_bin, "rotation:z", 0.0, 0.35)


## Kulový ohňostroj v barvě hráče. Sám po sobě uklidí.
static func shell(parent: Node3D, pos: Vector3, color: Color, speed: float, amount := 320) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.9
	p.one_shot = true
	p.explosiveness = 1.0
	var move := ParticleProcessMaterial.new()
	move.spread = 180.0
	move.initial_velocity_min = speed * 0.82
	move.initial_velocity_max = speed
	move.damping_min = speed * 0.55
	move.damping_max = speed * 0.62
	move.gravity = Vector3(0, -1.1, 0)
	move.scale_min = 0.7
	move.scale_max = 1.5
	var fade := Gradient.new()
	var hot := color.srgb_to_linear() * 1.8
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.65, 1.0])
	fade.colors = PackedColorArray([Color(1.6, 1.5, 1.2, 1), hot, hot, Color(hot, 0)])
	move.color_ramp = GradientTexture1D.new()
	(move.color_ramp as GradientTexture1D).gradient = fade
	p.process_material = move
	p.draw_pass_1 = Look._dot(0.23, true)
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true
