extends PadGame
## Joystick a ráz, kruh kolem tlačítka ukazuje nabití.


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("RÁZ").pressed_down.connect(func() -> void: send({ram = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "UHNI!", "Červená zmizí.")
	button.charge = view.charge[me]
	if news("down", view.down[me]) and view.down[me]:
		TouchControl.buzz(420)
