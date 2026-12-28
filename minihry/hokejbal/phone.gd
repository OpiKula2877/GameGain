extends PadGame
## Páka běhá. Tlačítko s míčkem napřahuje a puštěním střílí, bez míčku je to ráz.


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("RÁZ")
	button.pressed_down.connect(func() -> void: send({hold = true}))
	# Nula je jen klid po postavení obrazovky. Ta nesmí vystřelit za hráče, který přišel z pauzy.
	button.released.connect(func(seconds: float) -> void: send({hold = false} if seconds > 0.0 else {calm = true}))


func _update(view: Dictionary) -> void:
	if view.phase == "ukaz" and view.rounds > 1:
		show_score(view)
		say("GÓL!" if view.last == me else "INKASUJEŠ", "Tak ještě jednou" if view.last == me else "Míček jde k tobě", Ui.LEAF if view.last == me else Ui.ROSE)
	else:
		say_rounds(view, "MÁŠ HO!" if view.has_ball else "BĚŽ!", "Podrž a pusť" if view.has_ball else "Ráz bere míček")
	button.text = "STŘELA" if view.has_ball else "RÁZ"
	button.charge = view.charge
	if news("ball", view.has_ball) and view.has_ball:
		TouchControl.buzz(35)
	if news("hits", view.hits[me]):
		TouchControl.buzz(150)
	if news("scores", view.scores):
		TouchControl.buzz(320)
