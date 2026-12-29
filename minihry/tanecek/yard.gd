class_name TanecekYard
extends Node3D
## Dvorek v letním podvečeru: tancovačka z prken, obří kazeťák a sousedé z paneláku.
## Kazeťák tepe do rytmu, značka uprostřed ukazuje zakázaný směr a řada žárovek odehrané doby.

const STAGE := 1.0
const BOX_SIZE := 1.18
const BOX := Vector3(0, STAGE, -2.15)
const BAN := Vector3(0, STAGE, 0.75)
const TURN := {nahoru = 0.0, dolu = PI, vlevo = PI / 2.0, vpravo = -PI / 2.0}
const OFF := Color("6d5c48")

var _speakers: Array[Node3D] = []
var _box: Node3D
var _ban: Node3D
var _ban_arrow: Node3D
var _bulbs: Array[MeshInstance3D] = []
var _lamps: Array[int] = []
var _banned := ""
var _spin: Tween


func _init() -> void:
	_environment()
	_ground()
	Look.add(self, "tanecek_podium")
	_box = Look.add(self, "tanecek_kazetak", BOX, 0.0, BOX_SIZE)
	for side: float in [-1.0, 1.0]:
		_speakers.append(Look.add(_box, "tanecek_membrana", Vector3(side * 1.6, 1.05, 0.42)))
		Look.shadowless(Look.add(self, "tanecek_girlanda", Vector3(side * 4.1, 6.05, -2.6), 0.0, 1.05))
		for x: float in [0.0, 8.3]:
			var pole := Shapes.add(self, Shapes.cone(0.07, 0.06, 6.2), Color("f2e4c4"), Vector3(side * x, 3.1, -2.75))
			pole.visible = x > 0.0
	_build_ban()
	for i in 10:
		_bulbs.append(Shapes.add(self, Shapes.ball(0.15), OFF, Vector3((i - 4.5) * 1.12, STAGE + 0.13, 1.88)))
	show_history([])


func _environment() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://herna/shadery/obloha.gdshader")
	look.set_shader_parameter("clouds", Look.texture("omitka", "barva"))
	for spec: Array in [["top", "1f8f9c"], ["middle", "86cdb4"], ["low", "ffd987"], ["glow", "ffc65a"], ["ground", "8a9a4a"]]:
		look.set_shader_parameter(spec[0], Color(spec[1]))
	look.set_shader_parameter("sun_dir", Vector3(-0.8, 0.3, 0.5))
	var sky := Sky.new()
	sky.sky_material = look
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8dcc0")
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Look._finish(env)
	env.glow_intensity = 0.4
	Look._add_environment(self, env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd08a")
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 40.0
	sun.look_at_from_position(Vector3(-0.75, 0.75, 0.8), Vector3.ZERO)
	add_child(sun)


func _ground() -> void:
	var lawn := Look.plate(self, "trava", Vector2(90, 60), 0.4, Color(1.15, 1.12, 0.55))
	lawn.position = Vector3(0, -0.02, -16)
	for spec: Array in [[-11.5, 0.12], [11.5, -0.12]]:
		var block := Look.add(self, "panelak_velky", Vector3(spec[0], 0, -15.5), spec[1], 1.25)
		Look.tint(block, "okno_svit", Color("e8b45a"), 0.5)
	for spec: Array in [["strom", -8.6, -6.6, 2.3], ["strom", 8.9, -7.2, 2.5], ["strom", 0.4, -13.0, 2.6], ["ker", -7.3, -4.2, 1.8], ["ker", 7.6, -4.4, 1.7],
			["ker", -4.6, -7.0, 2.0], ["ker", 4.9, -7.0, 2.0], ["pradlo", -10.8, -5.4, 1.5], ["klepadlo", 10.6, -4.6, 1.5]]:
		Look.add(self, spec[0], Vector3(spec[1], 0, spec[2]), spec[1] * 0.4 if spec[0] in ["strom", "ker"] else 0.25, spec[3])


func _build_ban() -> void:
	_ban = Look.add(self, "tanecek_zakaz", BAN)
	_ban_arrow = Look.add(_ban, "tanecek_sipka", Vector3(0, 1.55, 0.09), 0.0, 0.78)
	_ban_arrow.scale.z = 0.35
	Look.paint(_ban_arrow, Color("2a2024"))
	Shapes.add(_ban, Shapes.box(Vector3(1.12, 0.12, 0.05)), Color("e01a1a"), Vector3(0, 1.55, 0.15), Vector3(0, 0, PI / 4.0))
	_ban_arrow.visible = false


## Zákaz téhle doby. Nový se protočí, po výpadku stojí rovnou.
func show_ban(way: String, animated: bool) -> void:
	if way == _banned:
		return
	_banned = way
	if _spin:
		_spin.kill()
	if not animated:
		_ban.rotation.y = 0.0
		_turn_ban()
		return
	_spin = create_tween()
	_spin.tween_property(_ban, "rotation:y", PI / 2.0, 0.09).from(0.0)
	_spin.tween_callback(_turn_ban)
	_spin.tween_property(_ban, "rotation:y", 0.0, 0.3).from(-PI / 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _turn_ban() -> void:
	_ban_arrow.visible = _banned != ""
	_ban_arrow.rotation.z = TURN.get(_banned, 0.0)


## Zelená žárovka za shodu, červená za dobu, která se nepovedla.
func show_history(history: Array) -> void:
	var now: Array[int] = []
	for i in _bulbs.size():
		now.append(0 if i >= history.size() else (1 if history[i] else -1))
	if now == _lamps:
		return
	for i in _bulbs.size():
		if _lamps.is_empty() or now[i] != _lamps[i]:
			_bulbs[i].material_override = Shapes.material([Color("f0281c"), OFF, Color("4fc82c")][now[i] + 1], 0.0 if now[i] == 0 else 0.9)
			_bulbs[i].scale = Vector3.ONE * (1.0 if now[i] == 0 else 1.3)
	_lamps = now


func lamps() -> Array[int]:
	return _lamps


func bulb_place(i: int) -> Vector3:
	return _bulbs[i].position


## Tep hudby: kick je 1 při úderu a rychle padá k nule.
func thump(kick: float) -> void:
	for s in _speakers:
		s.position.z = 0.42 + 0.16 * kick
		s.scale = Vector3.ONE * (1.0 + 0.05 * kick)
	_box.scale = BOX_SIZE * Vector3(1.0 + 0.012 * kick, 1.0 + 0.025 * kick, 1.0)
