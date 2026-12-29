extends PhoneGame
## Jedno velké tlačítko, kouká se na PC.

var _button: HoldButton


func _build() -> void:
	_button = HoldButton.new("HOĎ!")
	_button.pressed_down.connect(func() -> void: send({tap = true}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_button.color = color()
	_button.charge = 1.0 if view.ready else 0.0
	if news("throws", view.throws) and not view.last.is_empty():
		TouchControl.buzz(60 if view.last.hit else 240)
	match view.phase:
		"priprava":
			say("Připravit…", "Koukej na štít.", Ui.CREAM)
		"hra":
			say("Zbývá %d" % (3 - view.throws), "Do volného místa!", color())
		_:
			say("%d ze 3" % view.points, "Štít to přežil." if view.points < 3 else "Štít to nepřežil.", Ui.LEAF if view.points > 0 else Ui.ROSE)
