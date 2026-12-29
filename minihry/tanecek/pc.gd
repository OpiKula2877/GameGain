extends SceneScreen
## Letní tancovačka na dvoře. Čtyři údery na rozmyšlenou, na pátý oba předvedou, co zvolili.

const Logic := preload("res://minihry/tanecek/logic.gd")
const EYE := Vector3(0, 3.7, 10.6)
const AIM := Vector3(0, 2.25, 0)
## Na konci jede pohled výš, aby tanečníci skákali pod velkým nápisem.
const END_EYE := Vector3(0, 3.5, 10.2)
const END_AIM := Vector3(0, 3.15, 0)
const CALL := Vector3(0, 3.9, 0)
const CALLS: Array[String] = ["SPOLU!", "SEHRANÍ!", "JAK JEDEN!", "TO SEDÍ!"]
const NAMES := {nahoru = "nahoru", dolu = "dolů", vlevo = "vlevo", vpravo = "vpravo"}

var _yard: TanecekYard
var _dancers: Array[TanecekDancer] = []
var _view := {}
var _filming := false


func _build() -> void:
	look(EYE, AIM)
	_yard = TanecekYard.new()
	world.add_child(_yard)
	for p in 2:
		var dancer := TanecekDancer.new(p, actor(p, Vector3.ZERO, 0.0, TanecekDancer.SIZE))
		world.add_child(dancer)
		_dancers.append(dancer)
	var side := 5.15
	crowd([Vector3(-side, 1, -1.3), Vector3(side, 1, -1.3), Vector3(-side - 1.3, 0, -2.6), Vector3(side + 1.3, 0, -2.6)] as Array[Vector3], 0.0, 1.2)
	for f in fans:
		f.rotation.y = -0.45 * signf(f.position.x)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	countdown(view.left if view.phase == "priprava" else 0.0, "TANČÍ SE!")
	title("Doba %d z %d" % [view.beat + 1, Logic.BEATS], Ui.CREAM)
	clock(view.left if view.phase == "doba" else -1.0, Logic.BEAT)
	_yard.show_ban(view.ban, not first)
	_yard.show_history(view.history)
	for d in _dancers:
		d.show_view(view)
	if first:
		for d in _dancers:
			d.dance(view, 10.0)
	_tell(view)
	if news("done", view.history.size()):
		_react(view)
	if view.phase == "konec":
		var good: bool = view.matches >= Logic.NEED
		if not _filming:
			_filming = true
			travel(END_EYE, END_AIM, 0.01 if first else 0.9)
		present({success = good}, "Taneční pár roku!" if good else "Každý jinou písničku")


func _tell(view: Dictionary) -> void:
	for p in 2:
		var text: String = "má krok" if view.answered[p] else "přemýšlí"
		if view.phase == "ukazka":
			text = "krok " + NAMES[view.moves[p]] if view.moves[p] != "" else "bez kroku"
			if view.cramps[p] != "":
				text += ", křeč " + NAMES[view.cramps[p]]
		elif view.phase != "doba":
			text = ""
		corner(p, text)
		if news("answered%d" % p, view.answered[p]) and view.answered[p] and view.phase == "doba":
			pop(pawns[p].position + Vector3(0, 2.3, 0.3), "Mám!", Ui.PLAYER[p], 0.42)
	match view.phase:
		"priprava":
			note("Oba stejný krok. Co je na značce, to nejde. Co bylo minule, taky ne.")
		"konec":
			note("Shody: %d, potřeba %d" % [view.matches, Logic.NEED], Ui.GOLD)
		_:
			note("Shody: %d, potřeba %d" % [view.matches, Logic.NEED])


## Jednorázové efekty na konci doby. Po výpadku se neopakují.
func _react(view: Dictionary) -> void:
	var i: int = view.history.size() - 1
	var together: bool = view.history[i]
	Look.burst(world, _yard.bulb_place(i) + Vector3(0, 0.1, 0.1), [Ui.LEAF if together else Color("ff3a2c")] as Array[Color], 14, 2.2, 0.07, true, 0.6)
	if together:
		pop(CALL, CALLS[_random.randi() % CALLS.size()], Ui.LEAF, 0.58)
		for p in pawns:
			confetti(p.position + Vector3(0, 1.8, 0.4))
		shake(0.3)
		cheer(1.0)
	elif view.moves.has(""):
		pop(CALL, "NIKDO NIC?" if view.moves[0] == view.moves[1] else "JEDEN SPÍ!", Ui.CREAM, 0.5)
	else:
		pop(CALL, "KAŽDÝ JINAK", Ui.ROSE, 0.5)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for d in _dancers:
		d.dance(_view, delta)
	var since: float = _view.since if _view.phase in ["doba", "ukazka"] else _age
	_yard.thump(exp(-fposmod(since, Logic.PULSE) * 9.0))
