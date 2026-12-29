extends PhoneGame
## Při schovávání nahoře tašky na zboží, dole na ukázání. Při hledání nahoře soupeřovy, dole vlastní.

const Logic := preload("res://minihry/paserak/logic.gd")

var _hide: BagShelf
var _point: BagShelf
var _search: BagShelf
var _step_hide: Label
var _step_point: Label
var _step_search: Label


func _build() -> void:
	add_score()
	_score.custom_minimum_size.y = 60
	_step_search = _step("Soupeřovy tašky")
	_search = _shelf(func(bag: int) -> void: send({search = bag}))
	_step_hide = _step("")
	_hide = _shelf(func(bag: int) -> void: send({hide = bag}))
	_step_point = _step("2. Na tuhle ukázat")
	_point = _shelf(func(bag: int) -> void: send({point = bag}))


func _step(text: String) -> Label:
	var l := Ui.label(text, 20, Ui.CREAM)
	add_child(l)
	return l


func _shelf(on_tap: Callable) -> BagShelf:
	var shelf := BagShelf.new()
	shelf.tapped.connect(on_tap)
	add_child(shelf)
	return shelf


func _update(view: Dictionary) -> void:
	show_score({scores = Logic.shown_scores(view), need = 0})
	var hiding: bool = view.phase == "schovani"
	for c: Control in [_point, _step_point]:
		c.visible = hiding
	for c: Control in [_search, _step_search]:
		c.visible = not hiding
	_step_hide.text = "1. Sem patří zboží" if hiding else "Moje tašky"
	_hide.goods = view.mine
	_hide.enabled = hiding and view.my_point < 0
	_hide.hand = -1 if hiding else view.my_point
	for shelf in [_hide, _point]:
		shelf.owner_id = me
		shelf.picked_color = color()
	_search.owner_id = 1 - me
	for shelf in [_hide, _search]:
		shelf.goods_picture = "vec_" + Logic.GOODS[view.round]
	if hiding:
		_show_hiding(view)
	elif view.phase == "hledani":
		_show_search(view)
	else:
		_show_result(view)


func _show_hiding(view: Dictionary) -> void:
	news("shown", false)
	_hide.picked = view.mine
	_point.hand = view.my_point
	_point.picked = view.my_point
	_point.enabled = view.my_point < 0 and view.mine >= 0
	_step_point.add_theme_color_override("font_color", Ui.CREAM if view.mine >= 0 else Ui.MUTED.darkened(0.3))
	if view.my_point >= 0:
		say("Kamenná tvář", "Pravda, nebo lež? Nic neříkat.", color())
	elif view.mine >= 0:
		say("Teď ukaž", "Klidně jinam. Zbývá %d s" % ceili(view.left), color())
	else:
		say("Schovej to", "Kolo %d ze %d, zbývá %d s" % [view.round + 1, Logic.ROUNDS, ceili(view.left)])


func _show_search(view: Dictionary) -> void:
	news("shown", false)
	_hide.picked = -1
	_search.goods = -1
	_search.hand = view.pointed[1 - me]
	_search.picked = view.my_search
	_search.picked_color = color()
	_search.enabled = view.my_search < 0
	if view.my_search >= 0:
		say("Tuhle!", "Rentgen už se zahřívá.", color())
	else:
		say("Kde to je?", "Ruka může lhát. Zbývá %d s" % ceili(view.left))


func _show_result(view: Dictionary) -> void:
	var shown: bool = Logic.revealed(view)
	var fresh := news("shown", shown)
	var theirs: int = view.hidden[1 - me]
	var found: bool = view.my_search == theirs
	_search.enabled = false
	_search.hand = view.pointed[1 - me]
	_search.picked = view.my_search
	_search.goods = theirs if shown else -1
	_hide.picked = view.searched[1 - me] if shown else -1
	_hide.picked_color = Ui.ROSE if view.searched[1 - me] == view.mine else Ui.LEAF
	_search.picked_color = color() if not shown else (Ui.LEAF if found else Ui.ROSE)
	if not shown:
		say("Rentgen…", "Koukej na PC.", color())
		return
	if fresh:
		TouchControl.buzz(80 + 70 * view.gain[me])
	if view.phase == "konec":
		var winner := Logic.leader(view.scores)
		var lead := 1 if winner < 0 else (2 if winner == me else 0)
		say(["Prohra", "Remíza", "Výhra!"][lead], ["Klec má aspoň střechu.", "Clo se platí napůl.", "Hranice nemají šanci."][lead],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead])
		return
	var smuggled: bool = view.searched[1 - me] != view.mine
	say("+%d" % view.gain[me] if view.gain[me] > 0 else "Nic",
			["Zabaveno. A nález žádný.", "Zabaveno na obou stranách.", "Moje prošlo, soupeřovo taky.", "Prošlo to a nález k tomu."][int(smuggled) * 2 + int(found)],
			Ui.LEAF if view.gain[me] > view.gain[1 - me] else (Ui.GOLD if view.gain[me] == view.gain[1 - me] else Ui.ROSE))
