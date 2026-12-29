extends PhoneGame
## Tlakoměr a jedno velké tlačítko. Reakci na záběr měří telefon od chvíle, kdy ho opravdu ukázal.

const CREAK := 0.11

var _gauge: LineGauge
var _button: HoldButton
var _bite := 0
## Kdy se záběr vykreslil, −1 žádný není.
var _bite_at := -1
var _bite_new := false
var _tight := false
var _next_buzz := 0.0


func _build() -> void:
	_gauge = LineGauge.new()
	add_child(_gauge)
	_button = HoldButton.new("TAHEJ")
	_button.custom_minimum_size.y = 236
	_button.size_flags_vertical = Control.SIZE_FILL
	_button.pressed_down.connect(_pull)
	_button.released.connect(func(_seconds: float) -> void:
		_gauge.holding = false
		send({hold = false}))
	add_child(_button)


func _pull() -> void:
	_gauge.holding = true
	if _bite_at >= 0:
		send({hold = true, bite = _bite, ms = Time.get_ticks_msec() - _bite_at})
	else:
		send({hold = true})


func _update(view: Dictionary) -> void:
	var state: String = view.state[me]
	_gauge.color = color()
	_gauge.show_state(state, view.tension[me], view.force, view.pulled[me])
	if state == "zabral":
		if _bite != view.bite[me] or _bite_at < 0 and not _bite_new:
			_bite = view.bite[me]
			_bite_new = true
			TouchControl.buzz(180)
	else:
		_bite_at = -1
		_bite_new = false
	_tight = state == "boj" and view.tension[me] > 0.74 and not view.over
	_button.enabled = not view.over
	_button.text = "KLEPNI!" if state == "zabral" else "TAHEJ"
	_button.color = Ui.GOLD if state == "zabral" else (Ui.ROSE if _tight else color())
	if news("snaps", view.snaps[me]):
		TouchControl.buzz(400)
	if view.over:
		var lead := int(signf(view.pulled[me] - view.pulled[1 - me]))
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Kapr zůstal ve vaně. Bude v ní i zítra.", "Oba kapři si oddechli.", "Vánoce jsou zachráněné."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Čekej na záběr.", Ui.CREAM)
	else:
		_say_state(state, view)


func _say_state(state: String, view: Dictionary) -> void:
	match state:
		"ceka":
			say("Ticho…", "Klepání naslepo kapra plaší.", Ui.MUTED)
		"zabral":
			say("ZABRAL!", "Klepni a drž!", Ui.GOLD)
		"prasklo":
			say("Prásk.", "Navazuje se nový vlasec.", Ui.ROSE)
		_:
			if _tight:
				say("POVOL!", "Vlasec už sténá.", Ui.ROSE)
			elif view.tension[me] < 0.42:
				say("TAHEJ!", "Je to volné jak tepláky.", color())
			else:
				say("Jde to!", "Takhle to držet.", Ui.LEAF)


func _process(delta: float) -> void:
	# Čas běží až od snímku, na kterém je záběr vidět.
	if _bite_new and _bite_at < 0:
		_bite_at = Time.get_ticks_msec()
	_next_buzz -= delta
	if _tight and _next_buzz <= 0.0:
		_next_buzz = CREAK
		TouchControl.buzz(35)
