extends SceneScreen
## Dvě řady garáží v noci. Hráči do nich svítí baterkami a při odhalení se vrata otevřou.

const WIDE := 2.98
const TORCH_HEIGHT := 0.95
const UPPER := Vector3(0, 2.76, -3.4)

var _garages := {}
var _phase := ""
var _torches: Array[Node3D] = []
var _aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _goal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _next_look: Array[float] = [0.0, 0.4]
## Baterky leží na zemi: při odhalení jde výbava stranou, ruce jsou potřeba na radost.
var _dropped := false
var _lamps: Array[MeshInstance3D] = []
var _show: Tween


func _build() -> void:
	look(Vector3(0, 4.7, 13.4), Vector3(0, 2.7, 0))
	Look.add_night(world, 0.012)
	Look.plate(world, "beton", Vector2(90, 60), 0.32, Color(0.52, 0.5, 0.6))
	_surroundings()
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, Vector3(side * 5.15, 0, 4.0), -side * 1.9, 1.5)
		pawns[p].reach("vpred", 0.01, p)
		_torches.append(_torch(p))
		_aim[p] = Vector3(side * 3.0, 1.0, 0)
		_goal[p] = _aim[p]
	var bar := Shapes.add(world, Shapes.box(Vector3(3.2, 0.5, 0.25)), Color("2b2838"), Vector3(0, 3.05, -0.3))
	bar.material_override = Look.surface("kov", bar.material_override)
	for i in 4:
		_lamps.append(Shapes.add(world, Shapes.ball(0.18), Color("4a4658"), Vector3((i - 1.5) * 0.72, 3.05, -0.14)))


func _surroundings() -> void:
	for spec: Array in [["panelak", -15.0, -24.0, 3.3, 0.25], ["panelak", -4.5, -29.0, 3.6, 0.0], ["panelak", 6.0, -27.0, 3.4, -0.1],
			["panelak", 16.5, -24.0, 3.3, -0.3], ["strom", -9.4, -3.0, 2.3, 0.0], ["strom", 9.8, -3.6, 2.5, 1.0], ["sud", -7.7, 0.6, 1.4, 0.0],
			["sud", -8.6, 1.3, 1.4, 1.0], ["lucerna", 7.6, 1.2, 2.3, PI], ["kamen", 8.8, 2.4, 0.7, 0.0]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])
	lamp(Vector3(6.9, 2.6, 1.6), Color("ffb060"), 3.0, 7.0)
	lamp(Vector3(-7.5, 3.4, 3.0), Color("8fb4ff"), 1.6, 8.0)
	# Horní řada stojí na náspu, před ní je střecha dolní řady.
	var bank := Shapes.add(world, Shapes.box(Vector3(12.6, 2.7, 4.4)), Color("6d6470"), Vector3(0, 1.35, -5.7))
	bank.material_override = Look.surface("beton", bank.material_override)
	spot(Vector3(0, 10.0, 11.0), Vector3(0, 2.6, -1.0), Color("cfd4ff"), 4.0, 36.0)


func _torch(p: int) -> Node3D:
	var holder := Node3D.new()
	holder.position = pawns[p].position + Vector3(0.55 if p == 0 else -0.55, TORCH_HEIGHT, -0.35)
	world.add_child(holder)
	var body := Shapes.add(holder, Shapes.cone(0.1, 0.17, 0.5), Ui.PLAYER[p].darkened(0.3), Vector3.ZERO, Vector3(-PI / 2.0, 0, 0))
	(body.material_override as StandardMaterial3D).metallic = 0.6
	Shapes.add(holder, Shapes.ball(0.15, 0.4), Ui.PLAYER[p], Vector3(0, 0, -0.26), Vector3(PI / 2.0, 0, 0), 5.0)
	var light := SpotLight3D.new()
	light.light_color = Ui.PLAYER[p].lightened(0.15)
	light.light_energy = 9.0
	light.spot_range = 22.0
	light.spot_angle = 8.5
	light.spot_attenuation = 0.4
	light.shadow_enabled = true
	holder.add_child(light)
	# Paprsek ve vzduchu.
	var beam := MeshInstance3D.new()
	beam.mesh = Shapes.cone(1.0, 0.03, 1.0)
	beam.rotation.x = PI / 2.0
	beam.position.z = -0.5
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.albedo_color = Color(Ui.PLAYER[p], 0.075)
	beam.material_override = glow
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stretch := Node3D.new()
	stretch.name = "Paprsek"
	stretch.add_child(beam)
	holder.add_child(stretch)
	return holder


func garage(id: String) -> Garage:
	return _garages.get(id)


func _place_garages(list: Array) -> void:
	for i in list.size():
		var g := Garage.new(list[i].id, i, GarageNonsense.KINDS[(i * 3 + 1) % 8], spectators())
		g.position = Vector3((i % 4 - 1.5) * WIDE, 0, 0) + (UPPER if i > 3 else Vector3.ZERO)
		world.add_child(g)
		_garages[list[i].id] = g


func _update(view: Dictionary) -> void:
	if _garages.is_empty():
		_place_garages(view.garages)
	for g: Dictionary in view.garages:
		if g.closed:
			garage(g.id).board_up(_phase != "")
	clock(view.left if view.phase == "volba" else -1.0, view.total)
	title("Pokus %d ze %d" % [view.index + 1, view.rounds], Ui.CREAM)
	for p in 2:
		corner(p, "vybráno" if view.answered[p] else "vybírá")
	if view.phase == "volba":
		note("Na telefonu vyberte stejnou garáž. Potichu.")
	if view.phase != _phase:
		_phase = view.phase
		_show_lamps(view)
		match _phase:
			"volba":
				_begin_round()
			"odhaleni":
				_reveal(view)
			"konec":
				present({success = view.points >= view.need}, "Dva mozky, jedna garáž!" if view.points >= view.need else "Garáže zůstanou záhadou.")


## Světla na střeše: zelené shody, červené omyly, zbytek teprve přijde.
func _show_lamps(view: Dictionary) -> void:
	var done: int = view.index + (0 if view.phase == "volba" else 1)
	for i in _lamps.size():
		var color := Color("4a4658")
		if i < view.points:
			color = Ui.LEAF
		elif i < done:
			color = Color("ff3344")
		_lamps[i].material_override = Shapes.material(color, 2.6 if i < done else 0.0)


func _begin_round() -> void:
	present({})
	_dropped = false
	for g: Garage in _garages.values():
		g.close()
		if not g.is_boarded:
			g.light_bulb(Color.BLACK, false)
	for p in 2:
		pawns[p].slump(false)
		pawns[p].reach("vpred", 0.2, p)


func _reveal(view: Dictionary) -> void:
	note("")
	var picks: Array = view.choices
	var together: bool = view.gain > 0
	for p in 2:
		_goal[p] = _face_of(picks[p][0]) if picks[p] != [] else Vector3(0, -0.5, 8.0)
		if picks[p] != []:
			garage(picks[p][0]).light_bulb(Ui.LEAF if together else Ui.PLAYER[p])
	if _show:
		_show.kill()
	_show = create_tween()
	_show.tween_interval(0.8)
	_show.tween_callback(func() -> void:
		for p in 2:
			if picks[p] != []:
				garage(picks[p][0]).open()
		shake(0.4))
	_show.tween_interval(0.65)
	_show.tween_callback(_react.bind(picks, together))
	_show.tween_interval(2.5)
	_show.tween_callback(func() -> void:
		for g: Garage in _garages.values():
			g.close())


func _react(picks: Array, together: bool) -> void:
	verdict("SHODA!" if together else ("Každý jinam" if not picks.has([]) else "Někdo spal"), Ui.LEAF if together else Ui.ROSE)
	_dropped = true
	if together:
		var at := _face_of(picks[0][0])
		confetti(at + Vector3(-0.8, 0.6, 0.6))
		confetti(at + Vector3(0.8, 0.6, 0.6))
	for p in pawns:
		if together:
			p.celebrate()
			p.reach("nahoru")
		else:
			p.slump()


func _face_of(id: String) -> Vector3:
	return garage(id).position + Vector3(0, 1.05, 0)


func _process(delta: float) -> void:
	super(delta)
	for p in 2:
		if _phase == "volba" and not _garages.is_empty():
			_wander(p, delta)
		_aim[p] = Smooth.vec(_aim[p], _goal[p], 6.0 if _phase == "volba" else 9.0, delta)
		var torch := _torches[p]
		torch.position.y = Smooth.num(torch.position.y, 0.17 if _dropped else TORCH_HEIGHT, 7.0, delta)
		torch.look_at(_aim[p] + Vector3(sin(_age * 5.0 + p) * 0.05, cos(_age * 4.0 + p) * 0.05, 0))
		var reach := torch.position.distance_to(_aim[p])
		(torch.get_node("Paprsek") as Node3D).scale = Vector3(reach * 0.15, reach * 0.15, reach)


## Než se odhalí volby, bloudí baterka náhodně. Kdyby mířila na vybranou garáž, prozradila by ji.
func _wander(p: int, delta: float) -> void:
	_next_look[p] -= delta
	if _next_look[p] > 0.0:
		return
	_next_look[p] = _random.randf_range(0.5, 1.3)
	var open := _garages.values().filter(func(g: Garage) -> bool: return not g.is_boarded)
	_goal[p] = (open[_random.randi() % open.size()] as Garage).position + Vector3(_random.randf_range(-0.5, 0.5), 1.0, 0)
