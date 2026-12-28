extends PadGame
## Joystick a paprsek na podržení. Kruh kolem tlačítka ukazuje, jak vysoko už kráva je.

var _cow: TextureRect


func _build() -> void:
	add_score()
	_cow = Ui.picture("vec_krava", 76.0)
	middle.add_child(Ui.center(_cow))
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("PAPRSEK").pressed_down.connect(func() -> void: send({beam = true}))
	button.released.connect(func(_seconds: float) -> void: send({beam = false}))


func _update(view: Dictionary) -> void:
	var loaded: bool = not view.cargo[me].is_empty()
	say_rounds(view, "DOMŮ!" if loaded else "UNÁŠEJ!")
	_cow.modulate = Color.WHITE if loaded else Color(1, 1, 1, 0.18)
	button.charge = 1.0 if loaded else (view.lift[me] if view.lift[me] > 0.0 else -1.0)
	if news("loaded", view.loaded[me]):
		TouchControl.buzz(90)
	# Obojí se musí zapamatovat hned, jinak by telefon zabručel dvakrát.
	var lost := news("lost", view.lost[me])
	var stabbed := news("stabbed", view.stabbed[me])
	if lost or stabbed:
		TouchControl.buzz(300)
	if news("scores", view.scores[me]):
		TouchControl.buzz(60)
