extends PhoneGame
## Celá spodní část je na švihy. Nahoře je vidět, v jakém jsem pruhu a kdo vede.

var _area: LaneSwipe
var _gap: GapBar


func _build() -> void:
	_gap = GapBar.new()
	add_child(_gap)
	_area = LaneSwipe.new()
	_area.swiped.connect(func(way: String, _speed: float) -> void:
		if way != "dolu":
			send({move = way}))
	add_child(_area)


func _update(view: Dictionary) -> void:
	_gap.left = me
	_gap.show_gap(view.pos)
	_area.color = color()
	_area.show_rider(view.lane[me], view.air[me] > 0.0, view.crash[me] > 0.0)
	if news("falls", view.falls[me]):
		TouchControl.buzz(260)
	if news("cans", view.cans[me]):
		TouchControl.buzz(70)
	var gap: float = view.pos[me] - view.pos[1 - me]
	if view.over:
		var lead := 0 if absf(gap) < 0.5 else signi(roundi(gap * 10.0))
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Koloběžka zůstane v potoce.", "Vrátit, zaplatit, jít pěšky.", "Půjčovna chce zpátky řídítka."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Švih do stran mění pruh.", Ui.CREAM)
	elif view.crash[me] > 0.0:
		say("Au.", "Vstává se.", Ui.ROSE)
	elif view.boost[me] > 0.0:
		say("TURBO!", "Srdce si stěžovat nebude.", Ui.LEAF)
	else:
		say("JEĎ!", "", color())
