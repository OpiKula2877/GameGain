extends PhoneGame
## Jedno velké tlačítko. Kouká se na PC, telefon jen seká.

var _button: HoldButton


func _build() -> void:
	_button = HoldButton.new("SEKNI")
	_button.pressed_down.connect(func() -> void: send({tap = true}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_button.color = color()
	_button.enabled = view.phase == "hra" and view.ready
	if news("blow", [view.log, view.last]) and not view.ready:
		TouchControl.buzz(200 if view.last.hit else 60)
	match view.phase:
		"priprava":
			say("Připravit…", "Koukej na sekeru na PC.", Ui.CREAM)
		"hra" when view.ready:
			say("Poleno %d" % (view.log + 1), "Sekni přesně nad středem.", color())
		"hra":
			say("KŘACH!" if view.last.hit else "Vedle", "", Ui.LEAF if view.last.hit else Ui.ROSE)
		_:
			say("%d ze 3" % view.points, "Zbytek se dotopí nábytkem." if view.points < 3 else "Špalek má dost.", Ui.LEAF if view.points > 0 else Ui.ROSE)
