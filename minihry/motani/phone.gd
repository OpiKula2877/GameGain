extends PhoneGame
## Tři kroky za sebou, na telefonu je vždycky jen ten jeden, který se zrovna dělá.

const Logic := preload("res://minihry/motani/logic.gd")

var _pour: FillPad
var _tilt: Tilt
var _paper: RollPad
var _marks: RollMarks
var _step := 0


func _build() -> void:
	_pour = FillPad.new()
	add_child(_pour)
	_tilt = Tilt.new()
	_tilt.size_flags_vertical = Control.SIZE_FILL
	_tilt.custom_minimum_size.y = 150
	_tilt.tilted.connect(func(value: float) -> void:
		_pour.tilt = value
		if _step == 0:
			send_live({tilt = value}))
	add_child(_tilt)
	_paper = RollPad.new()
	_paper.rolled.connect(func(state: Array, finished: bool) -> void:
		if finished:
			send({roll = state})
		else:
			send_live({roll = state}))
	_paper.sealed.connect(func(state: Array) -> void: send({seal = state}))
	add_child(_paper)
	_marks = RollMarks.new()
	add_child(_marks)


func _update(view: Dictionary) -> void:
	_step = view.step[me]
	var jury: bool = view.phase == "porota" or _step > 2
	for c: Array in [[_pour, _step == 0], [_tilt, _step == 0], [_paper, _step in [1, 2]], [_marks, jury]]:
		c[0].visible = c[1]
	for c: Variant in [_pour, _tilt, _paper]:
		c.color = color()
	_pour.show_state(view.bag[me], view.fill[me], _step == 0 and view.phase == "prace", view.limit[me])
	_paper.show_state(view.curve, view.roll[me])
	_paper.sealing = _step == 2
	_paper.enabled = view.phase == "prace" and view.rest[me] <= 0.0
	_marks.show_points(me, view.points)
	if news("step", _step) or news("shown", view.shown):
		TouchControl.buzz(80)
	_tell(view)


func _tell(view: Dictionary) -> void:
	if view.over:
		var mine: int = view.points[me].reduce(func(a: int, b: int) -> int: return a + b)
		var theirs: int = view.points[1 - me].reduce(func(a: int, b: int) -> int: return a + b)
		var lead := signi(mine - theirs)
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Porota by to nekouřila ani zadarmo.", "Porota žádá odvetu.", "Rukodělná práce, první jakost."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.phase == "porota":
		say("Porota", "Tváří se, že tomu rozumí.", Ui.CREAM)
	elif view.phase == "priprava":
		say(str(ceili(view.ready_in)), "Pytel se řídí náklonem telefonu.", Ui.CREAM)
	elif _step == 0:
		say("SYP!", "Podle čárkované čáry.", color())
	elif _step == 1:
		say("ZAVIŇ!", "Obkresli čáru až do konce.", color())
	elif _step == 2:
		say("ZALEP!", "Jeden rovný tah. Druhý nebude.", Ui.GOLD)
	else:
		say("Hotovo", "Porota si brousí tužky.", Ui.LEAF)
