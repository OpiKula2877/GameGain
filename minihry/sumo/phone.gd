extends PadGame
## Joystick a ráz ramenem. Kruh kolem tlačítka ukazuje, kdy půjde znovu.


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("RÁZ").pressed_down.connect(func() -> void: send({ram = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "STRKEJ!", "Pryč z gauče!")
	button.charge = view.charge[me]
	if news("hits", view.hits[me]):
		TouchControl.buzz(140)
	if news("out", view.out[me]) and view.out[me]:
		TouchControl.buzz(350)
