extends SceneScreen
## Dva na trubce nad sídlištěm. Vítr je vidět na rukávu, prádle i listí, pád končí v matracích a oblaku peří.

const EYE := Vector3(0, 2.5, 11.4)
const AIM := Vector3(0, 0.75, 0)
const SPOT := 2.7
const SIZE := 1.4
## Vyhlášení počká, až dopadne i druhý.
const TELL_AFTER := 1.0
const FEATHERS: Array[Color] = [Color.WHITE, Color("fff1d6"), Color("e4f3ff")]

var _roof: ZabradliRoof
var _balancers: Array[ZabradliBalancer] = []
var _view := {}
var _over_for := -1.0
var _told := false


func _build() -> void:
	look(EYE, AIM)
	_roof = ZabradliRoof.new(_random)
	world.add_child(_roof)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var b := ZabradliBalancer.new(actor(p, Vector3.ZERO, 0.0, SIZE))
		b.position.x = side * SPOT
		b.bed = Vector3(0, _roof.bed_height, ZabradliRoof.PILE_Z)
		b.paint(Ui.PLAYER[p])
		b.landed.connect(_land.bind(p))
		world.add_child(b)
		_balancers.append(b)
	crowd([Vector3(-4.75, ZabradliRoof.DECK, -0.75), Vector3(4.75, ZabradliRoof.DECK, -0.75), Vector3(-0.75, ZabradliRoof.DECK, -0.9),
			Vector3(0.85, ZabradliRoof.DECK, -0.9)] as Array[Vector3], 0.0, 1.05)
	title("Zábradlí")


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		_roof.blow(view.wind, view.force, 0.0, true)
		for p in 2:
			_balancers[p].lean(view.angle[p], view.swing[p], 0.0, true)
			if view.fallen[p] >= 0.0:
				_balancers[p].lie(signf(view.angle[p]))
	countdown(view.ready_in, "DRŽ SE!")
	for p in 2:
		if view.fallen[p] >= 0.0 and not _balancers[p].is_down():
			_balancers[p].tumble(signf(view.angle[p]))
			pop(_balancers[p].position + Vector3(0, 1.2, 0.5), ["JÉÉÉ!", "UÁÁÁ!", "MAMI!"][_random.randi() % 3], Ui.PLAYER[p], 0.7)
		corner(p, _state(p))
	_say(view)
	if view.over and _over_for < 0.0:
		_over_for = 0.0


func _state(p: int) -> String:
	if _view.fallen[p] >= 0.0:
		return "dole za %d s" % roundi(_view.fallen[p])
	return "visí na vlásku" if absf(_view.angle[p]) > 0.6 else "drží se"


func _say(view: Dictionary) -> void:
	if view.over:
		note("")
	elif view.ready_in > 0.0:
		note("Kdo spadne později, vyhrává. Matrace jsou vyzkoušené. Jednou.")
	else:
		note("Vánek" if view.force < 0.2 else ("Fouká" if view.force < 0.45 else ("Fičí" if view.force < 0.75 else "Vichřice!")),
				Ui.CREAM if view.force < 0.75 else Ui.ROSE)


func _land(p: int) -> void:
	_roof.bounce(p)
	shake(0.6)
	var at := _balancers[p].position + _balancers[p].bed
	Look.burst(world, at + Vector3(0, 0.4, 0), FEATHERS, 110, 5.5, 0.13, false, 1.9)
	pop(at + Vector3(0, 0.9, 0.6), "ŽUCH!", Ui.CREAM, 0.8)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_roof.blow(_view.wind, _view.force, delta)
	if _over_for < 0.0:
		for p in 2:
			_balancers[p].lean(_view.angle[p], _view.swing[p], delta)
		return
	_over_for += delta
	if _over_for >= TELL_AFTER and not _told:
		_told = true
		_finale()


func _finale() -> void:
	var a: float = _view.fallen[0] if _view.fallen[0] >= 0.0 else INF
	var b: float = _view.fallen[1] if _view.fallen[1] >= 0.0 else INF
	var winner := -1 if a == b else (0 if a > b else 1)
	for p in 2:
		if p == winner or (winner < 0 and not _balancers[p].is_down()):
			_balancers[p].get_up()
	if winner >= 0:
		var side: float = _balancers[winner].position.x * 0.45
		var low := _balancers[winner].is_down()
		travel(Vector3(side, 1.6 if low else 2.8, 10.6), Vector3(side, -0.35 if low else 1.4, 0), 0.8)
	present({winner = winner})
