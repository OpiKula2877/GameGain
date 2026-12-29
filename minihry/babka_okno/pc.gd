extends SceneScreen
## Babka v okně: dvorek z boku, dva chodníčky z křoví ke vchodu a nad nimi babka s baterkou.

const Logic := preload("res://minihry/babka_okno/logic.gd")
const EYE := Vector3(0.1, 4.7, 13.2)
const AIM := Vector3(0.1, 2.45, 0)
## Jak daleko od sebe mají na konci stát.
const ROOM := 2.6
const SCOLDS: Array[String] = ["VIDÍM TĚ!", "UŽ JSEM TI ŘEKLA!", "TEN KEŘ CHODÍ!", "JÁ TO ŘEKNU MÁMĚ!"]

var _view := {}
var _granny: BabkaOknoGranny
var _sneakers: Array[BabkaOknoSneaker] = []
var _over := false


func _build() -> void:
	look(EYE, AIM)
	world.add_child(BabkaOknoYard.new())
	_granny = BabkaOknoGranny.new()
	_granny.position = BabkaOknoYard.SILL
	world.add_child(_granny)
	for p in 2:
		var figure := actor(p, Vector3.ZERO, 0.0, BabkaOknoSneaker.SIZE)
		world.remove_child(figure)
		_sneakers.append(BabkaOknoSneaker.new(p, figure))
		world.add_child(_sneakers[p])


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	title("Babka v okně", Ui.CREAM)
	clock(view.left if view.phase not in ["priprava", "konec"] else -1.0, view.total)
	countdown(view.ready_in, "PLIŽ SE!")
	_granny.pose("klid" if view.phase == "priprava" else view.phase, first)
	for p in 2:
		var caught: bool = view.caught[p] > 0.0
		_sneakers[p].follow(view.pos[p] / Logic.DOOR, view.moving[p], caught, first)
		corner(p, _state(view, p))
		if news("catches%d" % p, view.catches[p]):
			_scold(p, view.catches[p])
	_say(view)
	if view.phase == "konec":
		_finish(view, first)


func _state(view: Dictionary, p: int) -> String:
	if view.phase == "konec":
		return "u vchodu" if view.pos[p] >= Logic.DOOR else "zůstává venku"
	if view.caught[p] > 0.0:
		return "běží zpátky"
	return "plíží se" if view.moving[p] else "dělá keř"


func _say(view: Dictionary) -> void:
	match view.phase:
		"varovani":
			note("Něco slyšela…", Ui.GOLD)
		"kouka":
			note("BABKA KOUKÁ! Ani hnout!", Ui.ROSE)
		"klid":
			note("Babka sleduje seriál.")
		_:
			note("")


func _scold(p: int, count: int) -> void:
	_granny.scold()
	shake(0.6)
	var at := _sneakers[p].position
	# Zadnímu se nadává o patro výš, ať se dvě výčitky nepřekryjí.
	# Dlouhá výčitka na kraji dvora se posune, ať je vidět celá.
	var words := SCOLDS[count % SCOLDS.size()]
	var edge := 7.2 - words.length() * 0.21
	pop(Vector3(clampf(at.x, -edge, edge), at.y + (3.3 if p == 0 else 2.4), at.z + 0.3), words, Ui.ROSE, 0.5)
	Look.burst(world, at + Vector3(0, 0.8, 0), [Color("7fb23a"), Color("4f8a2a"), Color("e8413a")] as Array[Color], 30, 3.4, 0.1)


func _finish(view: Dictionary, at_once: bool) -> void:
	if _over:
		return
	_over = true
	var spots := [0, 1].map(func(p: int) -> float: return BabkaOknoYard.way(p, view.pos[p] / Logic.DOOR).x)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		if spots[0] != spots[1]:
			side = signf(spots[p] - spots[1 - p])
		# Vítěz zůstane, kde je, uhne poražený.
		var missing := maxf(0.0, ROOM - absf(spots[0] - spots[1]))
		_sneakers[p].stand(0.0 if p == view.winner else side * missing * (0.5 if view.winner < 0 else 1.0), at_once)
	if view.winner >= 0:
		var x := clampf(spots[view.winner], -4.4, 4.6)
		travel(Vector3(x, 3.5, 11.4), Vector3(x, 2.6, 0), 1.0)
	else:
		travel(Vector3(0, 4.2, 13.0), Vector3(0, 2.9, 0), 1.0)
	present({winner = view.winner})
