extends PhoneGame
## Prst posouvá pálku nahoru a dolů, stejně jako na obrazovce. Zbytek je vidět na PC.

var _pad: PaddlePad
var _placed := false
## Čas hry z posledního pohledu a kdy na telefon dorazil.
var _now := 0
var _came := 0


func _build() -> void:
	add_score()
	_score.custom_minimum_size.y = 66
	_pad = PaddlePad.new()
	_pad.moved.connect(func(place: float, speed: float) -> void:
		send_live({y = place, v = speed, at = _now + Time.get_ticks_msec() - _came}))
	_pad.rested.connect(func() -> void: send_live({v = 0.0}))
	add_child(_pad)


func _update(view: Dictionary) -> void:
	_now = view.now
	_came = Time.get_ticks_msec()
	show_score(view)
	_pad.color = color()
	_pad.player = me
	_pad.enabled = not view.over
	if not _placed:
		_placed = true
		_pad.value = view.y
	if news("hits", view.hits[me]):
		TouchControl.buzz(30)
		_pad.flash()
	if news("scores", view.scores) and view.last == 1 - me:
		TouchControl.buzz(220)
	_say(view)


func _say(view: Dictionary) -> void:
	if view.over:
		var lead: int = signi(view.scores[me] - view.scores[1 - me])
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Pálka byla křivá. Určitě.", "Beton nerozhodl.", "Beton má nového pána."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
		return
	match view.phase:
		"pripravit":
			say(str(ceili(view.ready_in)), "Prst nahoru, dolů. Nic víc.", Ui.CREAM)
		"podani":
			say("PODÁVÁŠ" if view.server == me else "PŘÍJEM", "Švih dá faleš" if view.server == me else "", color())
		"bod":
			say("Bod!" if view.last == me else "Vedle.", "", Ui.LEAF if view.last == me else Ui.ROSE)
		_:
			say("PINKEJ!", "", color())
