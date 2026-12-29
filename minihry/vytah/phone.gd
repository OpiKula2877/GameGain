extends PhoneGame
## Jedno tlačítko: drž a jede, pusť a dojede.

var _button: HoldButton


func _build() -> void:
	_button = HoldButton.new("DRŽ")
	_button.pressed_down.connect(func() -> void: send({hold = true}))
	_button.released.connect(func(_seconds: float) -> void: send({hold = false}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_button.color = color()
	_button.enabled = view.phase == "hra"
	match view.phase:
		"priprava":
			say("%d. patro" % view.target, "Pusť dřív, kousek ještě dojede.", Ui.CREAM)
		"hra":
			say("%d. patro" % view.target, "Pusť dřív, kousek ještě dojede.", color())
		_:
			say("Body: %d ze 3" % view.points, "Dveře se otvírají." if view.points > 0 else "Dál po schodech.", Ui.LEAF if view.points > 0 else Ui.ROSE)
