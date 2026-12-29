extends SceneScreen
## Dvůr za panelákem, neděle v noci. Dva peršany, dvě plácačky a sousedi, kteří ten rámus poslouchají.

const Logic := preload("res://minihry/klepadlo/logic.gd")
const SIZE := 1.75
const AT := 2.75
const FINDS := [["mince", 0.9], ["pizza_zuby", 1.0], ["pizza_ponozka", 1.0], ["kachna", 0.8], ["pizza_klobasa", 1.0], ["trpaslik", 0.7], ["automat_koruna", 0.8]]

var _carpets: Array[BeatenCarpet] = []
var _over := false


func _build() -> void:
	look(Vector3(0, 3.6, 10.6), Vector3(0, 2.25, 0))
	Look.add_night(world, 0.004)
	Look.plate(world, "trava", Vector2(60, 40), 0.4, Color("7f9470"))
	var path := Look.plate(world, "dlazba", Vector2(13.5, 5.0), 0.4, Color("b0a8b8"))
	path.position = Vector3(0, 0.02, 0.6)
	Look.add(world, "popelnice_dum", Vector3(0, 0, -5.4), 0.0, 1.15)
	Look.add(world, "strom", Vector3(-8.0, 0, -2.6), 0.0, 1.9)
	Look.add(world, "ker", Vector3(7.6, 0, -2.4), 0.0, 1.7)
	Look.add(world, "lavicka", Vector3(0, 0, -3.0), 0.0, 1.5)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var carpet := BeatenCarpet.new(p)
		carpet.position = Vector3(side * AT, 0, 0)
		world.add_child(carpet)
		_carpets.append(carpet)
		actor(p, Vector3(side * 5.0, 0, 0.7), -side * 0.7, SIZE)
	spot(Vector3(-1, 9, 8), Vector3(0, 1.6, 0), Color("ffdfae"), 8.0, 46.0)
	lamp(Vector3(0, 3.6, -2.0), Color("ffb060"), 2.4, 6.0)
	crowd([Vector3(-0.75, 0, -1.7), Vector3(0.75, 0, -1.7), Vector3(-6.7, 0, -0.9), Vector3(6.7, 0, -0.9)], 0.0, 1.3)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	if view.phase != "konec":
		note("Klepni, když je flek v kruhu. Naprázdno bod bere." if view.phase == "pripravit" else "")
	for p in 2:
		_carpets[p].show_beats(view.beats, view.done[p], view.time, Logic.AHEAD)
		corner(p, "série %d" % view.streak[p] if view.phase == "hra" else "")
		if news("hits%d" % p, view.hits[p]):
			_beat(p, view.grade[p])
		if news("finds%d" % p, view.finds[p]):
			_find(p, view.finds[p])
	if view.phase in ["ukaz", "konec"] and not _over:
		_over = true
		var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
		if winner >= 0:
			var x := AT * 1.3 * (-1.0 if winner == 0 else 1.0)
			travel(Vector3(x * 0.8, 3.2, 8.4), Vector3(x * 0.8, 2.3, 0), 1.0)
		present({winner = winner})


func _beat(p: int, grade: int) -> void:
	_carpets[p].beat(grade)
	pawns[p].squash(0.35)
	pawns[p].reach("vpred", 0.06)
	# Vedle koberce, ať nápis nezakryje další fleky.
	var at := Vector3((-1.0 if p == 0 else 1.0) * 0.85, _random.randf_range(2.3, 2.7), 0.6)
	pop(at, ["VEDLE", "+1", "+2", "−1"][grade], [Ui.MUTED, Ui.GOLD, Ui.LEAF, Ui.ROSE][grade], 0.34 + 0.12 * maxi(grade, 0))
	if grade == 2:
		shake(0.15)


## Z koberce vypadne, co se v něm roky hledalo.
func _find(p: int, count: int) -> void:
	var what: Array = FINDS[(count + p * 3) % FINDS.size()]
	var side := -1.0 if p == 0 else 1.0
	var from := Vector3(side * AT + _random.randf_range(-0.7, 0.7), 1.1, 0.4)
	var thing := Look.add(world, what[0], from, _random.randf_range(-0.6, 0.6), what[1])
	var t := create_tween()
	t.tween_property(thing, "position", Vector3(from.x + _random.randf_range(-0.4, 0.4), 0.05, _random.randf_range(1.4, 2.5)), 0.55) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	pop(Vector3(side * AT, BeatenCarpet.ROD + 0.15, 0.6), "NÁLEZ +%d" % Logic.FIND_POINTS, Ui.GOLD, 0.5)
	Look.burst(world, from, [Ui.GOLD, Color("fff1cf")] as Array[Color], 40, 4.0, 0.09, true, 0.7)
	shake(0.4)
	cheer(0.8)
