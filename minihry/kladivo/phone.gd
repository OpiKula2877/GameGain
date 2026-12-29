extends PhoneGame
## Kruh pod prstem a nad ním poslední hod.

var _pad: SpinPad


func _build() -> void:
	_pad = SpinPad.new()
	_pad.spun.connect(func(angle: float, speed: float) -> void: send_live({a = angle, w = speed}))
	_pad.let_go.connect(func(angle: float, speed: float) -> void: send({a = angle, w = speed, let = true}))
	add_child(_pad)


func _update(view: Dictionary) -> void:
	_pad.color = color()
	_pad.enabled = view.phase == "toc" and not view.gone[me]
	_pad.power = view.power[me]
	var mine: Array = view.throws[me]
	if news("throws", mine.size()):
		TouchControl.buzz(120 if mine[-1] > 0.0 else 350)
	match view.phase:
		"pripravit":
			say("%d. hod" % (view.throw + 1), "Kruž prstem, oba směry platí.", Ui.CREAM)
		"toc":
			if view.gone[me]:
				say("Letí!", "Teď už jen koukat.", color())
			else:
				say("Pusť v zeleném!" if view.power[me] > 0.5 else "Roztoč ho!", "%d. hod ze 3" % (view.throw + 1), color())
		"let":
			if view.flight >= 1.0:
				say("%s m" % _meters(mine[-1]), "Nejdelší %s m" % _meters(view.best[me]), Ui.LEAF if mine[-1] >= view.best[me] and mine[-1] > 0.0 else Ui.CREAM)
			else:
				say("Letí!", "Teď už jen koukat.", color())
		"konec":
			var lead := int(signf(view.best[me] - view.best[1 - me]))
			say(["Prohra", "Remíza", "Výhra!"][lead + 1], "%s m : %s m" % [_meters(view.best[me]), _meters(view.best[1 - me])],
					[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])


static func _meters(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")
