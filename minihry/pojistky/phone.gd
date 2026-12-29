extends PhoneGame
## Jeden telefon je skříň, druhý návod. Nadpis jen říká, co se má popisovat.

const MAX_ERRORS := 2
const WORK := {"draty": ["STŘIHEJ!", "Jaký je štítek? Návod zná drát."], "jistice": ["NAHAZUJ!", "Jaký je štítek? Návod zná páčky."],
		"tlacitka": ["MAČKEJ!", "Popiš obrázky. Návod zná pořadí."]}
const READ := {"draty": "Zjisti štítek, řekni barvu.", "jistice": "Zjisti štítek, řekni páčky zleva.",
		"tlacitka": "Najdi řádek se všemi čtyřmi."}

var _strip: PojistkyStrip
var _box: PojistkyBox
var _book: PojistkyBook


func _build() -> void:
	_strip = PojistkyStrip.new()
	add_child(_strip)
	_box = PojistkyBox.new()
	_box.acted.connect(func(data: Dictionary) -> void: send(data))
	add_child(_box)
	_book = PojistkyBook.new()
	add_child(_book)


func _update(view: Dictionary) -> void:
	var works := view.has("box")
	_box.visible = works
	_book.visible = not works
	var done: bool = view.done_in > 0.0 or (view.over and view.solved >= 3)
	_strip.show_state(mini(3, view.solved + int(view.done_in > 0.0)), view.errors, ceili(view.left))
	if works:
		var locked: bool = view.ready_in > 0.0 or view.wrong > 0.0 or view.done_in > 0.0 or view.over
		_box.show_box(view.box, locked, view.wrong > 0.0 or (view.over and not done), done)
	else:
		_book.show_page(view.book, view.kind)
	if view.over:
		_say_end(view)
	elif view.ready_in > 0.0:
		say("SKŘÍŇ" if works else "NÁVOD", "Mluvte spolu, telefon neukazuj.", color())
	elif view.done_in > 0.0:
		say("Svítí!", "O patro víc.", Ui.LEAF)
	elif view.wrong > 0.0:
		say("Prsk!", "Tohle nebylo ono.", Ui.ROSE)
	elif works:
		say(WORK[view.kind][0], WORK[view.kind][1], color())
	else:
		say("NAVIGUJ!", READ[view.kind], color())
	if news("errors", view.errors):
		TouchControl.buzz(300)
	if news("solved", view.solved):
		TouchControl.buzz(120)


func _say_end(view: Dictionary) -> void:
	if view.solved >= 3:
		say("Výhra!", "Barák svítí. Revize neproběhla.", Ui.LEAF)
	elif view.errors > MAX_ERRORS:
		say("Vyhořelo", "Aspoň bylo chvíli světlo.", Ui.ROSE)
	else:
		say("Pozdě", "Svíčky jsou ve sklepě.", Ui.ROSE)
