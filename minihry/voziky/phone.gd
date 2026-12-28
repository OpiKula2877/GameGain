extends PadGame
## Joystick řídí vozík, tlačítko dá nápor. Kruh kolem tlačítka ukazuje, kdy půjde zase.


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("NÁPOR!").pressed_down.connect(func() -> void: send({push = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "CINK!" if view.dazed else "SBÍREJ!", "Sype se ti to." if view.dazed else "")
	button.charge = view.charge
	if news("hits", view.hits[me]):
		TouchControl.buzz(320)
	if news("won", view.hits[1 - me]):
		TouchControl.buzz(110)
