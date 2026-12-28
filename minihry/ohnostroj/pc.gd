extends SceneScreen
## Silvestr v hliništi. Oba drží odpalovač, hodiny po chvíli zhasnou a pustit se má naráz.
## Shoda letí do nebe, neshoda do kontejneru.

const Logic := preload("res://minihry/ohnostroj/logic.gd")
const EYE := Vector3(0, 3.5, 10.8)
const AIM := Vector3(0, 2.35, 0)
## Když letí rakety, kouká se trochu výš.
const SKY_AIM := Vector3(0, 2.75, 0)
const CALLS: Array[String] = ["PARÁDA!", "JAKO Z PRAHY!", "NARÁZ!", "SOUSEDI ZUŘÍ!"]
const CALL := Vector3(0, 1.0, 1.9)
const LONG_AGO := 99.0

var _pit: OhnostrojPit
var _stands: Array[OhnostrojStand] = []
var _view := {}
## Vteřiny od výsledku. Záporné, dokud se drží.
var _since := -1.0
var _good := false
var _next_shell := 0.0


func _build() -> void:
	look(EYE, AIM)
	_pit = OhnostrojPit.new()
	world.add_child(_pit)
	for p in 2:
		var stand := OhnostrojStand.new(p, actor(p, Vector3.ZERO, 0.0, OhnostrojStand.SIZE))
		world.add_child(stand)
		_stands.append(stand)
	for side: float in [-1.0, 1.0]:
		lamp(Vector3(side * 4.4, 3.6, 3.4), Color("ffc27a"), 3.2, 7.5)
	lamp(Vector3(0, 3.4, 2.6), Color("ffd59a"), 2.2, 7.0).light_specular = 0.0
	crowd([Vector3(-7.9, 0, -2.4), Vector3(7.9, 0, -2.4), Vector3(-5.1, 0, -3.4), Vector3(5.1, 0, -3.4)] as Array[Vector3], 0.0, 1.25)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	title("Raketa %d z %d" % [mini(view.round + 1, Logic.ROUNDS), Logic.ROUNDS], Ui.CREAM)
	clock(view.left if view.phase == "drzeni" else -1.0, Logic.HOLD_SECONDS)
	_pit.show_clock(view)
	_pit.show_history(view.history)
	for s in _stands:
		s.show_view(view, first)
	_time_flight(view, first)
	_tell(view)
	if news("relit", view.relit):
		pop(CALL, "ZHASLO!", Ui.CREAM, 0.5)
	_pit.burn(view.phase == "konec" and view.matches < Logic.NEED)
	if view.phase == "konec":
		var good: bool = view.matches >= Logic.NEED
		present({success = good}, "Sousedi tleskají!" if good else "Hoří jen kontejner")


## Let se od výsledku počítá sám, pohled jen určí začátek. Po výpadku se minulý výbuch neopakuje.
func _time_flight(view: Dictionary, first: bool) -> void:
	var flying: bool = view.phase in ["vysledek", "konec"]
	if flying and (_since < 0.0 or news("flight", view.history.size())):
		_good = view.history[-1]
		_since = Logic.SHOW_SECONDS - view.left if view.phase == "vysledek" else LONG_AGO
		if _good:
			travel(EYE, SKY_AIM, 0.01 if first else 0.5)
	elif not flying and _since >= 0.0:
		_since = -1.0
		travel(EYE, AIM, 0.6)
	for s in _stands:
		s.fly(_since, _good)


func _tell(view: Dictionary) -> void:
	for p in 2:
		var text := "počítá v hlavě"
		if view.phase == "drzeni":
			text = "drží" if view.holding[p] else "má podržet"
		elif view.has("released"):
			text = Logic.seconds(view.released[p]) if view.released[p] >= 0.0 else "drží pořád"
		corner(p, text)
	var aim: String = Logic.seconds(view.target)
	match view.phase:
		"drzeni":
			note("Zadáno %s. Zapálí se, až budou držet oba." % aim)
		"hori":
			note("Zadáno %s. Pustit naráz!" % aim if view.clock >= 0.0 else "Hodiny zhasly. Zadáno %s, zbytek v hlavě." % aim)
		"vysledek":
			note(_reason(view), Ui.LEAF if view.history[-1] else Ui.ROSE)
		"konec":
			note("Společné rakety: %d, potřeba %d" % [view.matches, Logic.NEED], Ui.GOLD)


## Proč to vyšlo, nebo nevyšlo.
func _reason(view: Dictionary) -> String:
	var a: float = view.released[0]
	var b: float = view.released[1]
	if minf(a, b) < 0.0:
		return "Nikdo nepustil." if a == b else "%s drží pořád." % _names[0 if a < 0.0 else 1]
	var apart := "Rozdíl %s" % Logic.exact(absf(a - b))
	if view.history[-1]:
		return apart + ", to je naráz."
	if absf(a - b) > Logic.TOGETHER:
		return apart + ", smí být nejvýš %s." % Logic.seconds(Logic.TOGETHER)
	return "Naráz, ale moc daleko od zadání %s." % Logic.seconds(view.target)


## Rána na konci letu.
func _blast() -> void:
	if _good:
		for p in 2:
			OhnostrojPit.shell(world, _stands[p]._at(OhnostrojStand.SKY), Ui.PLAYER[p], 7.5)
		OhnostrojPit.shell(world, OhnostrojStand.SKY * Vector3(0, 1, 1), Ui.GOLD, 4.0, 160)
		pop(CALL, CALLS[_random.randi() % CALLS.size()], Ui.LEAF, 0.6)
		shake(0.4)
		cheer(1.4)
		return
	Look.burst(world, OhnostrojPit.BANG, [Color("ffb52e"), Color("ff5a1f"), Ui.PLAYER[0], Ui.PLAYER[1]] as Array[Color], 90, 6.0, 0.13, true, 1.0)
	_pit.kick()
	pop(CALL, "BUM. DO KONTEJNERU", Ui.ROSE, 0.42)
	shake(0.8)
	for p in pawns:
		p.squash(0.6)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for s in _stands:
		s.move(delta)
	if _since >= 0.0:
		var before := _since
		_since += delta
		if before < OhnostrojStand.BLAST and _since >= OhnostrojStand.BLAST:
			_blast()
		for s in _stands:
			s.fly(_since, _good)
	if _view.phase == "konec" and _view.matches >= Logic.NEED:
		_next_shell -= delta
		if _next_shell <= 0.0:
			_next_shell = 0.32
			OhnostrojPit.shell(world, Vector3(_random.randf_range(-6.5, 6.5), _random.randf_range(5.5, 8.0), -4.5),
					[Ui.PLAYER[0], Ui.PLAYER[1], Ui.GOLD, Ui.LEAF][_random.randi() % 4], _random.randf_range(4.0, 6.5), 200)
