extends PadGame
## Jen joystick. Uprostřed je, kolik nárazů gauč ještě snese a jak daleko je domů.

const ENDS := {"doma": ["Doma!", "Gauč stojí. Záda ne."], "pozde": ["Pozdě", "Přespí na schodech."], "rozbity": ["Po gauči", "Aspoň je lehčí."]}

var _meter: StehovaniMeter


func _build() -> void:
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	_meter = StehovaniMeter.new()
	middle.add_child(_meter)


func _update(view: Dictionary) -> void:
	_meter.show_state(view.hits, view.most, view.progress, view.mirror)
	match view.phase:
		"pripravit":
			say(str(maxi(1, ceili(view.ready_in))), "Chyť svůj konec.", Ui.CREAM)
		"konec":
			var words: Array = ENDS[view.why]
			say(words[0], words[1], Ui.LEAF if view.why == "doma" else Ui.ROSE)
		_:
			say("NES!", "Zbývá %d s" % ceili(view.left), color())
	if news("hits", view.hits):
		TouchControl.buzz(260)
	if news("home", view.why == "doma"):
		TouchControl.buzz(120)
