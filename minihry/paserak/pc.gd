extends SceneScreen
## Celní kontrola. Každý má svůj stůl se třemi taškami, na jednu ukazuje pěnová ruka.
## Pak na prohledávanou tašku sjede rentgen a vyhrává ten, komu to prošlo. Druhý jde do klece.

const Logic := preload("res://minihry/paserak/logic.gd")
const TABLE := Vector3(3.35, 0, 0.75)
const STAND := Vector3(3.35, PaserakHall.DAIS, -0.75)
const SIZE := 1.8
## Kam si vítěz vyskočí pro slávu.
const STAGE := Vector3(1.75, 0, 3.0)
const EYE := Vector3(0, 4.7, 10.9)
const AIM := Vector3(0, 2.15, 0)
const DOG := Vector3(0, 0, 2.3)

var _hall: PaserakHall
var _tables: Array[PaserakTable] = []
var _cages: Array[Node3D] = []
var _caps: Array[Node3D] = []
var _dog: Node3D
var _view := {}
var _stage := 0.0
var _winner := -1
var _over := false
var _fumble := 0.4
var _bark := 0.0
## Komu zboží zabavili, svěšenou hlavu zvedne až v dalším kole.
var _sulking: Array[bool] = [false, false]


func _build() -> void:
	look(EYE, AIM)
	_hall = PaserakHall.new()
	world.add_child(_hall)
	for p in 2:
		var side := _side(p)
		actor(p, STAND * Vector3(side, 1, 1), 0.0, SIZE)
		_caps.append(_give_cap(pawns[p]))
		var table := PaserakTable.new(p)
		table.position = TABLE * Vector3(side, 1, 1)
		world.add_child(table)
		_tables.append(table)
		var cage := Look.add(world, "paserak_klec", STAND * Vector3(side, 1, 1), 0.0, 1.05)
		cage.visible = false
		_cages.append(cage)
	crowd([Vector3(-6.75, 0, -0.7), Vector3(6.75, 0, -0.7), Vector3(-6.4, 0, -4.6), Vector3(6.4, 0, -4.6)] as Array[Vector3], 0.0, 1.5)
	for fan in fans:
		_give_cap(fan)
	_dog = Look.add(world, "kolobezky_pes", DOG, 0.0, 1.35)
	hud.sign(_names, "Pašerák")


## Pepa už služební čepici má.
func _give_cap(pawn: Pawn) -> Node3D:
	return pawn.wear("paserak_cepice") if pawn.id != "pepa" else null


static func _side(p: int) -> float:
	return -1.0 if p == 0 else 1.0


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	var time := -1.0
	if view.phase == "rentgen":
		time = Logic.SHOW_SECONDS - view.left
	elif view.phase == "konec":
		time = Logic.SHOW_SECONDS
	title("Kolo %d ze %d" % [view.round + 1, Logic.ROUNDS], Ui.CREAM)
	clock(view.left if view.phase in ["schovani", "hledani"] else -1.0, view.total)
	var scores := Logic.shown_scores(view)
	for p in 2:
		score(p, scores[p])
		_tables[p].show_state(view, time)
		if _caps[p]:
			_caps[p].visible = view.phase in ["hledani", "rentgen"]
		if news("ready%d" % p, view.ready[p]) and view.ready[p] and time < 0.0:
			pawns[p].hop()
	_tell(view)
	var shown := Logic.revealed(view)
	_hall.show_picture("vec_" + Logic.GOODS[view.round] if view.phase == "schovani" or shown else "koukej")
	if news("shown", shown) and shown:
		_react(view)
	if view.phase == "konec":
		_finish(view, first)


func _tell(view: Dictionary) -> void:
	match view.phase:
		"schovani":
			note("Do jedné tašky zboží, na jednu ukázat. Lhát se smí.")
			for p in 2:
				corner(p, "kamenná tvář" if view.ready[p] else "balí")
		"hledani":
			note("Kterou soupeřovu tašku otevřít? Kolem ukázané jde o dva body.")
			for p in 2:
				corner(p, "má jasno" if view.ready[p] else "větří")
		_:
			note("")
			for p in 2:
				corner(p, "")


## Co se stalo se zbožím hráče p.
func _react(view: Dictionary) -> void:
	for p in 2:
		var found: bool = view.searched[1 - p] == view.hidden[p]
		var points := Logic.stake(view.hidden[p], view.pointed[p], view.searched[1 - p])
		var bag := _tables[p].position + PaserakTable.at(view.hidden[p])
		if found:
			pop(bag + Vector3(0, 1.75, 0.8), "MÁM TĚ! +%d" % points, Ui.PLAYER[1 - p], 0.56)
			Look.burst(world, bag + Vector3(0, 0.6, 0.4), [Color("ff4a3a"), Color("ffd0a0")] as Array[Color], 40, 4.0, 0.1, true, 0.9)
			pawns[p].slump()
			_sulking[p] = true
			_bark = 1.6
			shake(0.45)
		else:
			pop(bag + Vector3(0, 2.3, 0.8), "PROŠLO! +%d" % points, Ui.PLAYER[p], 0.56)
			Look.burst(world, bag + Vector3(0, 1.0, 0.4), [Ui.GOLD, Ui.LEAF] as Array[Color], 40, 4.5, 0.1, false, 1.2)
			pawns[p].slump(false)
			pawns[p].hop()
			pawns[p].reach("nahoru")


func _finish(view: Dictionary, first: bool) -> void:
	if not _over:
		_over = true
		_winner = Logic.leader(view.scores)
		if first:
			_stage = 1.0
	present({winner = _winner})
	for t in _tables:
		t.pull_up(first)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_fumble_bags(delta)
	if _over:
		_stage = minf(1.0, _stage + delta / 0.65)
	for p in 2:
		if _view.phase in ["schovani", "hledani"]:
			if _sulking[p]:
				_sulking[p] = false
				pawns[p].slump(false)
			pawns[p].reach("vpred" if not _view.ready[p] else "klid", 0.3)
			pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, -_side(p) * 0.25 + 0.3 * sin(_age * 1.7 + p * 2.0), 5.0, delta)
		else:
			pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, 0.0, 6.0, delta)
		_place_at_the_end(p)
	_bark = maxf(0.0, _bark - delta)
	_dog.position = DOG + Vector3(sin(_age * 0.7) * 0.5, absf(sin(_age * 13.0)) * 0.22 if _bark > 0.0 else 0.0, 0)
	_dog.rotation.z = 0.05 * sin(_age * 9.0)


func _place_at_the_end(p: int) -> void:
	if not _over or _winner < 0:
		return
	var from := STAND * Vector3(_side(p), 1, 1)
	if p == _winner:
		pawns[p].position = from.lerp(STAGE * Vector3(_side(p), 1, 1), _stage) + Vector3(0, sin(_stage * PI) * 2.6, 0)
		return
	_cages[p].visible = true
	_cages[p].position = from + Vector3(0, 6.0 * (1.0 - _stage * _stage), 0)


## Při balení se vrtí náhodné tašky. Řídí to jen náhoda ve scéně, takže to nic neprozradí.
func _fumble_bags(delta: float) -> void:
	if _view.phase != "schovani":
		return
	_fumble -= delta
	if _fumble > 0.0:
		return
	_fumble = _random.randf_range(0.25, 0.6)
	var p := _random.randi() % 2
	if not _view.ready[p]:
		_tables[p].wobble[_random.randi() % 3] = 0.45
