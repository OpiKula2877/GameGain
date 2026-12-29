extends PadGame
## Páka běhá, podržení tlačítka posouvá dopad dál a puštění hází. Mezi pákou a tlačítkem je zásoba sněhu.


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("HOD")
	button.pressed_down.connect(func() -> void: send({hold = true}))
	# Nula je jen klid po postavení obrazovky. Ta nesmí hodit za hráče, který přišel z pauzy.
	button.released.connect(func(seconds: float) -> void: send({hold = false} if seconds > 0.0 else {calm = true}))


func _update(view: Dictionary) -> void:
	var empty: bool = view.snow == 0
	say_rounds(view, _title(view), ("Drž se hromady" if view.gather > 0.0 else "Běž k hromadě") if empty else "Koule: %d" % view.snow)
	button.text = "SNÍH!" if empty and view.charge < 0.0 else "HOD"
	# Plný kruh znamená, že je co hodit. Při nápřahu se plní znovu od nuly.
	button.charge = view.charge if view.charge >= 0.0 else float(not empty)
	if news("snow", view.snow):
		TouchControl.buzz(35)
	if news("hits", view.hits[me]):
		TouchControl.buzz(200)
	if news("scores", view.scores):
		TouchControl.buzz(120)


func _title(view: Dictionary) -> String:
	if view.dazed:
		return "PLESK!"
	if view.gather > 0.0:
		return "NABÍRÁŠ"
	if view.charge >= 0.0:
		return "PUSŤ!"
	return "DOŠEL SNÍH" if view.snow == 0 else "HÁZEJ!"
