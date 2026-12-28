extends SceneScreen
## Koupaliště: každý šlape na pumpu a na vodě mu roste plameňák. Uprostřed stojí měřicí prkno.

const SIZE := 1.45
const PUMP := Vector3(5.1, 0, 1.35)
const BIRD := Vector3(3.25, 0, -2.3)
## Kde pumpař stojí, když nepumpuje.
const ASIDE := Vector3(6.15, 0, 1.5)
const GAUGE := Vector3(0, -0.5, -3.7)

var _birds: Array[Flamingo] = []
var _pumps: Array[Node3D] = []
var _marks: Array[Node3D] = []
var _holding := [false, false]
var _pumping: Array[float] = [0.0, 0.0]
var _step: Array[float] = [0.0, 0.0]
var _phase := ""
var _round := -1
var _rider := -1
var _ride := 0.0


func _build() -> void:
	look(Vector3(0, 4.1, 11.6), Vector3(0, 2.3, 0))
	world.add_child(Lido.new())
	Look.add(world, "plamenak_metr", GAUGE, 0.0, 1.0)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var pump := Look.add(world, "plamenak_pumpa", _at(p, PUMP), 0.0, 1.5)
		Look.paint(pump, Ui.PLAYER[p])
		_pumps.append(pump)
		_hose(p)
		var bird := Flamingo.new(Ui.PLAYER[p])
		bird.position = _at(p, BIRD)
		# Koukají na sebe, trochu natočení k divákovi.
		bird.rotation.y = -side * (PI / 2.0 - 0.42)
		world.add_child(bird)
		_birds.append(bird)
		var mark := Shapes.add(world, Shapes.cone(0.0, 0.26, 0.62), Ui.PLAYER[p], GAUGE, Vector3(0, 0, side * PI / 2.0), 0.5)
		_marks.append(mark)
		actor(p, _at(p, ASIDE), -side * 0.75, SIZE)
	crowd([Vector3(-5.6, 0, -7.4), Vector3(-1.9, 0, -7.7), Vector3(2.6, 0, -7.5), Vector3(8.0, 0, -7.3)] as Array[Vector3], 0.0, 1.25)
	title("")


func _at(player: int, place: Vector3) -> Vector3:
	return Vector3(-place.x if player == 0 else place.x, place.y, place.z)


## Hadice od pumpy přes hranu do bazénu.
func _hose(p: int) -> void:
	var tubes := Tubes.new(Shapes.material(Color("f6f0e2")))
	var curve := Curve3D.new()
	for spec: Array in [[Vector3(5.1, 0.13, 0.75), Vector3(0, 0, -0.35)], [Vector3(4.75, 0.16, 0.45), Vector3(-0.2, 0.05, -0.2)],
			[Vector3(4.35, -0.45, -0.6), Vector3(-0.1, -0.35, -0.3)]]:
		var way := _at(p, spec[1])
		curve.add_point(_at(p, spec[0]), -way, way)
	tubes.line(curve.tessellate(4, 6.0), 0.055)
	tubes.finish()
	world.add_child(tubes)


func _update(view: Dictionary) -> void:
	var first := _phase == ""
	for p in 2:
		score(p, view.wins[p], view.need)
		_holding[p] = view.holding[p]
		var bird := _birds[p]
		bird.goal = view.size[p]
		bird.strained = view.strain[p] and not view.done[p]
		if news("strain%d" % p, view.strain[p]) and view.strain[p] and not view.burst[p]:
			pop(bird.position + Vector3(0, bird.top() + 0.35, 0.6), ["VRZ!", "SKŘÍP!"][p], Ui.ROSE, 0.5)
		if view.burst[p] and not bird.burst:
			_burst(p, first)
		elif not view.burst[p]:
			bird.burst = false
		if first:
			bird.jump()
		_mark(p, view)
	clock(view.left if view.phase == "foukani" else -1.0, 7.6)
	if view.phase != _phase or view.round != _round:
		_phase = view.phase
		_round = view.round
		_turn(view, first)
	if _phase == "priprava":
		countdown(view.left, "FOUKEJ!")
	else:
		countdown(0.0, "FOUKEJ!")


func _turn(view: Dictionary, first: bool) -> void:
	hud.sign(_names, "Plameňák")
	title("Kolo %d" % (view.round + 1), Ui.CREAM)
	match view.phase:
		"priprava":
			note("Větší plameňák bere kolo. Prasklý nebere nic.")
			present({})
			for p in pawns:
				p.rise()
				p.slump(false)
		"foukani":
			note("Kdo pustí, ten už nepřifoukne.")
		_:
			note("")
			_judge(view, first)


## Výsledek kola, po rozhodujícím rovnou vyhlášení.
func _judge(view: Dictionary, first: bool) -> void:
	var real := [0.0 if view.burst[0] else view.size[0], 0.0 if view.burst[1] else view.size[1]]
	var best := -1 if real[0] == real[1] else (0 if real[0] > real[1] else 1)
	if view.over:
		var winner := -1 if view.wins[0] == view.wins[1] else (0 if view.wins[0] > view.wins[1] else 1)
		if winner >= 0:
			_rider = winner
			_ride = 1.0 if first else 0.0
			_birds[winner].burst = false
			_birds[winner].goal = maxf(_birds[winner].goal, 0.35)
			var spot := _at(winner, BIRD)
			travel(spot * Vector3(0.75, 0, 1) + Vector3(0, 3.6, 9.2), spot * Vector3(0.75, 0, 1) + Vector3(0, 2.5, 0), 0.01 if first else 0.8)
		present({winner = winner}, "")
		return
	if best >= 0:
		verdict("Větší bere!" if real[1 - best] > 0.0 else ("Soupeři ruplo!" if view.burst[1 - best] else "Druhý zaspal"), Ui.PLAYER[best])
		pawns[best].celebrate()
		pawns[best].reach("nahoru")
		cheer(1.4)
	else:
		verdict("Ruplo oběma" if view.burst[0] and view.burst[1] else "Nastejno", Ui.GOLD)
	for p in 2:
		if p != best and not pawns[p].down:
			pawns[p].slump()


func _burst(p: int, quiet: bool) -> void:
	var bird := _birds[p]
	var at := bird.position + Vector3(0, bird.top() * 0.5, 0)
	bird.pop_now()
	if quiet:
		pawns[p].fall()
		return
	Look.burst(world, at, [Flamingo.PINK, Color("ff7fa8"), Ui.PLAYER[p], Color("ffe9d8")] as Array[Color], 150, 8.5, 0.17, false, 1.8)
	Look.burst(world, Vector3(at.x, 0, at.z), [Color("e8fbff"), Color("8fe2ee")] as Array[Color], 70, 5.0, 0.1, false, 1.0)
	pop(at + Vector3(0, 0.6, 1.0), "PRÁSK!", Ui.ROSE, 1.0)
	shake(1.0)
	pawns[p].fall()


## Šipka na měřicím prkně ukazuje, kam plameňák zrovna dosahuje.
func _mark(p: int, view: Dictionary) -> void:
	var side := -1.0 if p == 0 else 1.0
	var mark := _marks[p]
	mark.visible = not view.burst[p] and view.size[p] > 0.0
	mark.position = GAUGE + Vector3(side * 0.7, 0.75 + 3.3 * view.size[p], 0.12)


func _process(delta: float) -> void:
	super(delta)
	if _phase == "":
		return
	for p in 2:
		if p == _rider:
			_sail(p, delta)
		else:
			_pump(p, delta)


## Šlapání: měch klesá pod nohama, figurka na něm poskakuje. Jinak stojí vedle.
func _pump(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var on: bool = _phase in ["priprava", "foukani"] and _holding[p]
	_pumping[p] = Smooth.num(_pumping[p], 1.0 if on else 0.0, 14.0, delta)
	var pressing: bool = on and _phase == "foukani"
	if pressing:
		_step[p] += delta * lerpf(9.0, 19.0, _birds[p].goal)
	var squeeze := 0.5 + 0.5 * sin(_step[p]) if pressing else 0.0
	_pumps[p].scale.y = 1.5 * (1.0 - 0.45 * squeeze)
	var high := 0.29 * _pumps[p].scale.y * _pumping[p]
	var place := _at(p, ASIDE).lerp(_at(p, PUMP), _pumping[p])
	pawn.position = place + Vector3(0, high + (0.16 * absf(cos(_step[p])) if pressing else 0.0), 0)
	if _phase == "foukani" and not pawn.down:
		pawn.reach("stranou" if on else "klid")
	pawn.ring.visible = _pumping[p] < 0.3
	pawn.stride(1.6 if pressing else 0.0, delta)


## Vítěz skočí na svého plameňáka a slaví na něm.
func _sail(p: int, delta: float) -> void:
	var pawn := pawns[p]
	_ride = minf(1.0, _ride + delta / 0.7)
	var bird := _birds[p]
	var seat := bird.position + Vector3(0, 0.45 * bird.scale.x, 0)
	pawn.position = _at(p, ASIDE).lerp(seat, _ride) + Vector3(0, sin(_ride * PI) * 1.8, 0)
	pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 6.0, delta)
	pawn.stride(0.0, delta)
