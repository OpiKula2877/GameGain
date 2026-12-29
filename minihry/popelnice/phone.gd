extends PhoneGame
## Pytel se hází švihem nahoru. Kontejner je vidět jen na velké obrazovce.

var _area: BagArea


func _build() -> void:
	add_score()
	_area = BagArea.new()
	_area.thrown.connect(func(flick: Vector2) -> void: send({x = flick.x, y = flick.y}))
	add_child(_area)


func _update(view: Dictionary) -> void:
	show_score({scores = view.scores, need = 0})
	_area.player = me
	_area.color = color()
	_area.enabled = view.ready_in <= 0.0 and not view.over
	_area.show_reload(view.reload[me])
	if news("hits", view.hits[me]):
		TouchControl.buzz(120)
	if view.over:
		var lead: int = signi(view.scores[me] - view.scores[1 - me])
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Dvůr uklízí poražená strana.", "Dvůr smrdí napůl.", "Technické služby už volají."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Švihni nahoru. Rychleji = dál.", Ui.CREAM)
	elif view.double:
		say("ZA DVA!", "", Ui.GOLD)
	else:
		say("HÁZEJ!", "", color())
