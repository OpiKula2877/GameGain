extends SceneScreen
## Ordinace: dva pacienti na pohovkách, mezi nimi skvrna. Po volbě se promění v to, co kdo vidí.

const COUCH := Vector3(4.75, 0, 0.75)
## Sedák pohovky.
const SEAT := 0.76
const SIZE := 1.5
const EASEL := Vector3(0, 0, -0.55)
const BIG := 1.3
const PAPER := EASEL + Vector3(0, 2.45, 0.08) * BIG
const DOCTOR := Vector3(4.2, 0.78, -2.15)

var _blot: Blot
var _lamps: Array[MeshInstance3D] = []
var _phase := ""
var _index := -1
var _show: Tween


func _build() -> void:
	look(Vector3(0, 3.9, 11.4), Vector3(0, 3.35, 0))
	world.add_child(Surgery.new())
	Look.add(world, "skvrny_stojan", EASEL, 0.0, BIG)
	_blot = Blot.new()
	_blot.position = PAPER
	_blot.scale = Vector3.ONE * BIG
	world.add_child(_blot)
	for i in 5:
		_lamps.append(Shapes.add(world, Shapes.ball(0.13), Color("4a3a36"), EASEL + Vector3((i - 2) * 0.62, 0.65, 0.42)))
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var couch := Look.add(world, "skvrny_pohovka", Vector3(side * COUCH.x, 0, COUCH.z), 0.0 if p == 1 else PI)
		couch.scale = Vector3(1.05, 1.0, 1.05)
		# Leží nohama ke skvrně, hlavou na válci.
		actor(p, Vector3(side * (COUCH.x - 0.75), SEAT, COUCH.z), -side * PI / 2.0, SIZE)
		pawns[p].ring.visible = false
	crowd([DOCTOR, Vector3(-5.6, 0, -2.4), Vector3(-7.2, 0, -2.2), Vector3(7.3, 0, -2.2)] as Array[Vector3], 0.0, 1.35)
	fans[0].rotation.y = -0.45
	_lights()


func _lights() -> void:
	spot(Vector3(0, 7.5, 6.5), PAPER, Color("fff3dc"), 2.2, 22.0)
	spot(Vector3(-3.5, 8.0, 7.5), Vector3(-COUCH.x, 0.9, COUCH.z), Color("ffe2bd"), 5.5, 24.0)
	spot(Vector3(3.5, 8.0, 7.5), Vector3(COUCH.x, 0.9, COUCH.z), Color("ffe2bd"), 5.5, 24.0)
	lamp(Vector3(-4.0, 4.6, -1.6), Color("ffc58a"), 2.0, 6.5)
	# Koberec pod stojanem, jinak je uprostřed černá díra.
	lamp(Vector3(0, 2.2, 3.6), Color("ffd9ac"), 1.3, 6.0)
	lamp(Vector3(6.8, 3.6, -2.8), Color("7fa8ff"), 1.4, 4.0)


func _update(view: Dictionary) -> void:
	var first := _phase == ""
	var fresh: bool = view.index != _index
	title("Skvrna %d z %d" % [view.index + 1, view.rounds], Ui.CREAM)
	clock(view.left if view.phase == "volba" else -1.0, view.total)
	for p in 2:
		corner(p, "má jasno" if view.answered[p] else "zírá")
	if view.phase == _phase and view.index == _index:
		return
	_phase = view.phase
	_index = view.index
	if _show:
		_show.kill()
	match _phase:
		"volba":
			_begin(view, not first)
		"odhaleni":
			_blot.show_blot(view.blot, false)
			_reveal(view)
		"konec":
			note("")
			_show_lamps(view.points, view.index + 1)
			if fresh:
				_blot.show_blot(view.blot, false)
				_blot.turn_into(view.choices, false)
			_get_up()
			var good: bool = view.points >= view.need
			present({success = good}, "Stejná diagnóza!" if good else "Každý blázen jinak")


func _begin(view: Dictionary, animated: bool) -> void:
	present({})
	verdict("")
	note("Co to je? Oba vyberte totéž. Nahlas se diagnóza neříká.")
	_show_lamps(view.points, view.index)
	_blot.show_blot(view.blot, animated)
	for p in pawns:
		p.slump(false)
		p.fall()


## Zelené shody, červené omyly, zbytek teprve přijde.
func _show_lamps(points: int, done: int) -> void:
	for i in _lamps.size():
		var color := Color("4a3a36")
		if i < points:
			color = Ui.LEAF
		elif i < done:
			color = Color("ff3344")
		_lamps[i].material_override = Shapes.material(color, 2.2 if i < done else 0.0)


func _reveal(view: Dictionary) -> void:
	note("")
	var together: bool = view.gain > 0
	_show_lamps(view.points - view.gain, view.index)
	_blot.turn_into(view.choices, true)
	_show = create_tween()
	_show.tween_interval(1.25)
	_show.tween_callback(func() -> void:
		_show_lamps(view.points, view.index + 1)
		verdict("Shoda!" if together else ("Někdo usnul" if view.choices.has([]) else "Každý jinak!"), Ui.LEAF if together else Ui.ROSE)
		_get_up()
		for p in pawns:
			if together:
				p.celebrate()
				p.reach("nahoru")
			else:
				p.slump()
		if together:
			confetti(PAPER + Vector3(0, 0.4, 0.8))
			cheer(1.6))


## Z lehu se figurky postaví na pohovku.
func _get_up() -> void:
	for p in pawns:
		p.rise()


func _process(delta: float) -> void:
	super(delta)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var pawn := pawns[p]
		# Vleže kouká na skvrnu, vestoje se natočí k divákovi.
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, -side * (PI / 2.0 if pawn.down else 0.5), 8.0, delta)
		if pawn.down:
			pawn.position.y = SEAT + sin(_age * 1.6 + p) * 0.02
