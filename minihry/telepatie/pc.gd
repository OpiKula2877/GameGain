extends SceneScreen
## Televizní studio. Cedníky na hlavách čtou myšlenky, shoda je propojí bleskem.

const GAP := 1.45

var _screen: Label3D
var _stands: Array[Node3D] = []
var _things: Array[Node3D] = []
var _marks: Array[SpotLight3D] = []
var _options: Array = []
var _picked: Array = []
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
	_screen = text3d(tv, Vector3(0, 3.1, -0.17), 0.6, Ui.CREAM, 5.3)
	_screen.shaded = false
	for i in 4:
		var at := Vector3((i - 1.5) * GAP, 0, 0.9)
		_stands.append(Look.add(world, "podium", at, 0.0, 0.62))
		_marks.append(spot(at + Vector3(0, 5.5, 2.5), at + Vector3(0, 0.6, 0), Color("ffe9c8"), 7.0, 11.0, false))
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


## Obrázky, které zrovna stojí na stupíncích.
func shown() -> Array:
	return _things.map(func(t: Node3D) -> String: return t.get_meta("decor"))


func connected() -> bool:
	return _beam.visible


func _update(view: Dictionary) -> void:
	title("Kolo %d z 5" % (view.index + 1), Ui.CREAM)
	clock(view.left if view.phase == "vyber" else -1.0, 12.0)
	if view.options != _options:
		_set_things(view.options)
	var choices: Array = view.get("choices", ["", ""])
	_picked = choices
	for i in 4:
		var both: bool = choices[0] == _options[i] and choices[1] == _options[i]
		var color := Color("ffe9c8")
		if both:
			color = Ui.LEAF
		elif choices[0] == _options[i]:
			color = Ui.PLAYER[0]
		elif choices[1] == _options[i]:
			color = Ui.PLAYER[1]
		_marks[i].light_color = color
		_marks[i].light_energy = 16.0 if choices.has(_options[i]) else (7.0 if view.phase == "vyber" else 1.0)
	var match_found: bool = view.phase != "vyber" and choices[0] != "" and choices[0] == choices[1]
	if view.phase == "vyber":
		_screen.text = "Myslete na to samé"
		note(["Čtou se myšlenky", "Jedna hlava už má jasno"][mini(view.answered.count(true), 1)], Ui.GOLD)
	else:
		_screen.text = "Shody: %d ze 3" % view.matches
		note("Jedna mysl!" if match_found else "Tak nic. Mozky mimo dosah.", Ui.GOLD)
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


func _set_things(options: Array) -> void:
	_options = options.duplicate()
	for t in _things:
		t.queue_free()
	_things.clear()
	for i in 4:
		var thing := Look.model(options[i])
		thing.set_meta("decor", options[i])
		_fit(thing, 1.0)
		thing.position = _stands[i].position + Vector3(0, 0.2, 0)
		world.add_child(thing)
		_things.append(thing)


## Různě velké modely zmenší na stejnou výšku a postaví je na zem.
static func _fit(thing: Node3D, size: float) -> void:
	var bounds := AABB()
	for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var box := m.transform * m.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var k := size / maxf(bounds.size.y, maxf(bounds.size.x, bounds.size.z) * 0.85)
	thing.scale = Vector3.ONE * k
	for child: Node3D in thing.get_children():
		child.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)


func _process(delta: float) -> void:
	super(delta)
	for p in 2:
		_helmets[p].rotation.z = sin(_age * 3.0 + p) * 0.04
	for i in _things.size():
		_things[i].rotation.y = sin(_age * 0.9 + i) * 0.6
		# Vybrané předměty se při odhalení zvednou, ostatní klesnou do stínu.
		var lift := 0.55 if _picked.has(_options[i]) else 0.0
		_things[i].position.y = lerpf(_things[i].position.y, _stands[i].position.y + 0.2 + lift, 1.0 - exp(-delta * 9.0))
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
