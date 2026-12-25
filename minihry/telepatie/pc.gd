extends SceneScreen
## Televizní kvíz. Cedníky na hlavách čtou myšlenky, shoda je propojí bleskem.

var _question: Label3D
var _buttons: Array[Node3D] = []
var _texts: Array[Label3D] = []
var _helmets: Array[Node3D] = []
var _glow: Array[OmniLight3D] = []
var _beam: MeshInstance3D
var _phase := ""


func _build() -> void:
	look(Vector3(0, 2.75, 9.6), Vector3(0, 2.35, 0))
	Look.add_indoor(world, Color("9a86d8"), 0.35)
	Look.plate(world, "drevo", Vector2(26, 16), 0.28, Color(0.72, 0.42, 0.30))
	for i in 9:
		Look.add(world, "opona", Vector3((i - 4) * 2.7, 0, -3.4), 0.0, 1.1)
	for side: float in [-1.0, 1.0]:
		Look.add(world, "opona", Vector3(side * 6.6, 0, -0.8), side * -0.9, 1.1)
	var tv := Look.add(world, "obrazovka", Vector3(0, 0, -1.7))
	_question = text3d(tv, Vector3(0, 3.1, -0.17), 0.5, Ui.CREAM, 5.3)
	_question.shaded = false
	for i in 4:
		var b := Look.add(world, "tabule", Vector3(-1.32 if i % 2 == 0 else 1.32, 1.45 - 0.92 * (i / 2), 0.3))
		_buttons.append(b)
		_texts.append(text3d(b, Vector3(0, 0, 0.115), 0.25, Ui.CREAM, 2.2))
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		Look.add(world, "podium", Vector3(side * 4.05, 0, 0.6), 0.0, 1.15)
		actor(p, Vector3(side * 4.05, 0.32, 0.6), -side * 0.45, 1.6)
		_helmets.append(pawns[p].wear("cednik", 1.12))
		_glow.append(lamp(Vector3(side * 4.05, 3.1, 0.9), Color("66e0ff"), 0.0, 3.0))
		spot(Vector3(side * 5.5, 7.5, 6.0), Vector3(side * 4.05, 0.9, 0.6), Color("ffe3c0"), 9.0, 17.0)
	spot(Vector3(0, 8.0, 7.0), Vector3(0, 1.8, -1.0), Color("ffd9e8"), 6.0, 30.0)
	spot(Vector3(-7, 7.5, 1.0), Vector3(-2, 2.0, -3.4), Color("b14dff"), 6.0, 40.0, false)
	spot(Vector3(7, 7.5, 1.0), Vector3(2, 2.0, -3.4), Color("ff4d8a"), 5.0, 40.0, false)
	_beam = MeshInstance3D.new()
	_beam.mesh = ImmediateMesh.new()
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(1.2, 3.0, 3.6)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam.material_override = light
	_beam.visible = false
	world.add_child(_beam)


func option_texts() -> Array:
	return _texts.map(func(l: Label3D) -> String: return l.text)


func connected() -> bool:
	return _beam.visible


func _update(view: Dictionary) -> void:
	title("Otázka %d z 5     Shody: %d, potřeba 3" % [view.index + 1, view.matches], Ui.CREAM)
	_question.text = view.q
	var choices: Array = view.get("choices", [-1, -1])
	for i in 4:
		_texts[i].text = view.options[i]
		var color := Color("4a3478")
		if choices[0] == i and choices[1] == i:
			color = Color("2f9e2f")
		elif choices[0] == i:
			color = Ui.PLAYER[0].darkened(0.3)
		elif choices[1] == i:
			color = Ui.PLAYER[1].darkened(0.35)
		Look.paint(_buttons[i], color, 0.45 if choices.has(i) else 0.12)
	var match_found: bool = view.phase != "otazka" and choices[0] >= 0 and choices[0] == choices[1]
	if view.phase != "otazka":
		note("Jedna mysl!" if match_found else "Tak nic. Mozky mimo dosah.", Ui.GOLD)
	else:
		var n: int = view.answered.count(true)
		note("%d     %s" % [ceili(view.left), ["Nikdo ještě neodpověděl", "Jeden už ví"][mini(n, 1)]], Ui.GOLD)
	if view.phase == _phase:
		return
	_phase = view.phase
	_beam.visible = match_found
	for l in _glow:
		l.light_energy = 3.0 if match_found else 0.0
	if match_found:
		for p in pawns:
			p.celebrate()
		confetti(Vector3(-4.05, 3.0, 0.8))
		confetti(Vector3(4.05, 3.0, 0.8))


func _process(delta: float) -> void:
	super(delta)
	for p in 2:
		_helmets[p].rotation.z = sin(_age * 3.0 + p) * 0.04
	if _beam.visible:
		_draw_beam()


## Klikatý blesk od cedníku k cedníku.
func _draw_beam() -> void:
	const STEPS := 26
	var from := _helmets[0].global_position + Vector3(0, 0.75, 0)
	var to := _helmets[1].global_position + Vector3(0, 0.75, 0)
	var mesh: ImmediateMesh = _beam.mesh
	mesh.clear_surfaces()
	for strand in 3:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in STEPS + 1:
			var t := i / float(STEPS)
			var wild := sin(t * PI)
			var p := from.lerp(to, t) + Vector3(0, wild * 1.6 + randf_range(-0.14, 0.14) * wild, randf_range(-0.1, 0.1) * wild)
			var half := 0.028 - strand * 0.007
			mesh.surface_add_vertex(p + Vector3(0, half, 0))
			mesh.surface_add_vertex(p - Vector3(0, half, 0))
		mesh.surface_end()
