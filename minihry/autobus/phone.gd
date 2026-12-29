extends PhoneGame
## Plocha na švihy. Co řidič chystá, je jen na PC.

const WORDS := {"vlevo": "Vlevo!", "vpravo": "Vpravo!", "nahoru": "Dopředu!", "dolu": "Dozadu!"}

var _pad: SwipeArea


func _build() -> void:
	add_score()
	_pad = SwipeArea.new("")
	_pad.swiped.connect(func(way: String, _speed: float) -> void: send({way = way}))
	add_child(_pad)


func _update(view: Dictionary) -> void:
	var go: String = WORDS.get(view.answered, "Drž se!")
	say_rounds(view, go, "Koukej na tabuli nad řidičem.")
	_pad.color = color()
	_pad.enabled = view.phase == "hra"
	if news("falls", view.falls[me]):
		TouchControl.buzz(400)
	if news("holds", view.holds[me]):
		TouchControl.buzz(50)
