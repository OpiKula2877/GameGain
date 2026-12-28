extends PadGame
## Joystick a dělo. Kruh kolem tlačítka ukazuje nabíjení, řádek pod nadpisem počet odrazů.


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("PAL!").pressed_down.connect(func() -> void: send({fire = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "BUM!" if view.down[me] else "JEĎ!", BounceColors.text(view.bounce))
	if view.phase == "hra":
		_sub.add_theme_color_override("font_color", BounceColors.of(view.bounce))
	button.charge = 0.0 if view.down[me] else view.charge[me]
	if news("bounce", view.bounce) and view.bounce > 0:
		TouchControl.buzz(60)
	if news("hits", view.hits[me]):
		TouchControl.buzz(380)
	if news("won", view.hits[1 - me]):
		TouchControl.buzz(120)
