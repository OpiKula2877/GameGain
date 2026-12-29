extends PhoneGame
## Šest run k naťukání. Dokud kámen řadu ukazuje, jsou zhasnuté.

var _pad: RunePad


func _build() -> void:
	_pad = RunePad.new()
	_pad.chosen.connect(func(rune: int) -> void: send({rune = rune}))
	add_child(_pad)


func _update(view: Dictionary) -> void:
	_pad.color = color()
	_pad.enabled = view.input
	var next_row := news("row", view.row)
	if news("typed", [view.row, view.entered, view.phase]) and not view.last.is_empty() \
			and (view.entered > 0 or next_row or view.phase == "vysledek"):
		_pad.flash(view.last.rune, view.last.right)
		if not view.last.right:
			TouchControl.buzz(260)
	match view.phase:
		"priprava":
			say("Připravit…", "Koukej na kámen.", Ui.CREAM)
		"hra":
			if view.input:
				say("Ťukej! %d/%d" % [view.entered, view.length], "", color())
			else:
				say("Pamatuj si", "%d. řada ze 3" % (view.row + 1), Ui.CREAM)
		_:
			say("%d ze 3" % view.points, "Havran to věděl." if view.points < 3 else "Havran je v šoku.", Ui.LEAF if view.points > 0 else Ui.ROSE)
