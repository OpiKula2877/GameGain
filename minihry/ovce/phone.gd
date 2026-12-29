extends PadGame
## Jen joystick, uprostřed počet ovcí v ohradě.

func _build() -> void:
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))


func _update(view: Dictionary) -> void:
	if news("home", view.home):
		TouchControl.buzz(120)
	if view.over:
		say("Doma!" if view.success else "Nic", "Stádo hlásí plný stav." if view.success else "V ohradě %d z %d." % [view.home, view.need],
				Ui.LEAF if view.success else Ui.ROSE)
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Připravit…", Ui.CREAM)
	else:
		say("%d z %d" % [view.home, view.need], "v ohradě", color())
