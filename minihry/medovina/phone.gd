extends PhoneGame
## Jedno tlačítko na podržení. Puštění platí hned a napořád.

var _button: HoldButton


func _build() -> void:
	_button = HoldButton.new("LEJ")
	_button.pressed_down.connect(func() -> void: send({hold = true}))
	_button.released.connect(func(seconds: float) -> void:
		if seconds > 0.0:
			send({hold = false}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_button.color = color()
	var fresh: bool = view.level <= 0.0
	_button.enabled = view.phase == "priprava" or (view.phase == "hra" and (fresh or view.pouring))
	match view.phase:
		"priprava":
			say("Připravit…", "Koukej na rysku.", Ui.CREAM)
		"hra":
			if view.pouring:
				say("Teče!", "Pusť dřív, než si myslíš.", color())
			elif fresh:
				say("Drž!", "Pěna po puštění ještě doroste.", color())
				# Prst na tlačítku už od přípravy platí taky.
				if _button.is_held():
					send_live({hold = true})
			else:
				say("Pění…", "Teď už to nejde vzít zpátky.", Ui.CREAM)
		_:
			if view.spilled:
				say("Přelito", "Medvědi děkují.", Ui.ROSE)
			else:
				say(["Vedle", "Jeden bod", "Dva body", "Po rysku!"][view.points], "", Ui.LEAF if view.points > 0 else Ui.ROSE)
	if news("phase", view.phase) and view.phase == "vysledek":
		TouchControl.buzz(80 if view.points > 0 else 300)
