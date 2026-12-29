extends PhoneGame
## Švih od míče ke koši. Šipka říká, o kolik míč odnese vítr, tolik se míří na druhou stranu.

var _pad: ThrowPad


func _build() -> void:
	_pad = ThrowPad.new()
	_pad.thrown.connect(func(power: float, side: float) -> void: send({power = power, side = side}))
	add_child(_pad)


func _update(view: Dictionary) -> void:
	_pad.color = color()
	_pad.need = view.need
	_pad.wind = view.wind
	_pad.enabled = view.phase == "hra" and view.ready
	if news("points", view.points):
		TouchControl.buzz(200)
	match view.phase:
		"priprava":
			say("Připrav se", "Švihni od míče ke koši.", Ui.CREAM)
		"hra":
			if view.ready:
				say("%d. hod" % (view.shots + 1), "Šipka je vítr. Miř proti němu.", color())
			else:
				say("Letí…", "Teď už jen čumět.", Ui.CREAM)
		_:
			say("Body: %d ze 3" % view.points, "Beze síťky to nešustí." if view.points > 0 else "Míč měl jiné plány.", Ui.LEAF if view.points > 0 else Ui.ROSE)
