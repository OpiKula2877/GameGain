extends PhoneGame
## Držet a včas pustit. Telefon bzučí s úlem.

var _button: HoldButton
var _buzzing := false
var _next := 0.0


func _build() -> void:
	_button = HoldButton.new("DRŽ")
	_button.pressed_down.connect(func() -> void: send({hold = true}))
	_button.released.connect(func(_seconds: float) -> void: send({hold = false}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_button.color = Ui.ROSE if view.buzz else color()
	# Zapíná se až s hrou, dřívější stisk by logika neviděla.
	_button.enabled = view.phase == "hra"
	_button.text = "PUSŤ?" if view.buzz else "DRŽ"
	_buzzing = view.buzz and view.phase == "hra"
	if news("stung", view.stung) and view.stung:
		TouchControl.buzz(600)
	match view.phase:
		"priprava":
			say("Připravit…", "Až to začne, chytni a drž.", Ui.CREAM)
		"hra" when view.buzz:
			say("BZZZZZ!", "Pustit, nebo riskovat?", Ui.ROSE)
		"hra" when view.time > 0.0:
			say("Medu: %d ze 3" % view.honey, "Puštění je konečné.", color())
		"hra":
			say("Sahej!", "Chytni tlačítko a drž.", color())
		_:
			if view.stung:
				say("Žihadlo!", "Med zůstal včelám.", Ui.ROSE)
			else:
				say("%d ze 3" % view.points, "Včely si to budou pamatovat.", Ui.LEAF if view.points > 0 else Ui.ROSE)


func _process(delta: float) -> void:
	_next -= delta
	if _buzzing and _next <= 0.0:
		_next = 0.12
		TouchControl.buzz(60)
