extends PhoneGame
## Jedno velké tlačítko. Nad ním roste plameňák a telefon pod palcem vrže s ním.

const CREAK := 0.13

var _bird: FlamingoGauge
var _button: HoldButton
var _creaking := false
var _next_buzz := 0.0


func _build() -> void:
	add_score()
	_bird = FlamingoGauge.new()
	add_child(_bird)
	_button = HoldButton.new("FOUKEJ")
	_button.custom_minimum_size.y = 236
	_button.size_flags_vertical = Control.SIZE_FILL
	_button.pressed_down.connect(func() -> void: send({hold = true}))
	_button.released.connect(func(_seconds: float) -> void: send({hold = false}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_score.show_score(me, view.wins, view.need)
	_bird.show_size(view.size[me], view.burst[me])
	_creaking = view.phase == "foukani" and view.strain[me] and view.holding[me]
	_button.color = Ui.ROSE if _creaking else color()
	_button.enabled = view.phase in ["priprava", "foukani"] and not view.done[me]
	if news("burst", view.burst[me]) and view.burst[me]:
		TouchControl.buzz(400)
	if view.over:
		var lead: int = signi(view.wins[me] - view.wins[1 - me])
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Došel dech.", "Dva balonky, žádná sláva.", "Plíce jako kovářské měchy."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
		return
	match view.phase:
		"priprava":
			say(str(ceili(view.left)), "Větší bere kolo, prasklý nic.", Ui.CREAM)
		"foukani":
			if view.done[me]:
				say("Prásk." if view.burst[me] else "Zavřeno", "Teď už jen koukat.", Ui.ROSE if view.burst[me] else color())
			elif _creaking:
				say("Vrže to!", "Pustit, nebo ještě kousek?", Ui.ROSE)
			else:
				say("Foukej!", "Puštění je konečné.", color())
		_:
			_say_round(view)


func _say_round(view: Dictionary) -> void:
	if view.burst[me]:
		say("Prásk.", "Gumu najdou až na podzim.", Ui.ROSE)
	elif view.burst[1 - me] or view.size[me] > view.size[1 - me]:
		say("Kolo je tvoje!", "Velikost rozhodla.", Ui.LEAF)
	elif view.size[me] == view.size[1 - me]:
		say("Nastejno", "Kolo si nechává plavčík.", Ui.MUTED)
	else:
		say("Malý", "Druhý plameňák je větší.", Ui.ROSE)


func _process(delta: float) -> void:
	_next_buzz -= delta
	if _creaking and _next_buzz <= 0.0:
		_next_buzz = CREAK
		TouchControl.buzz(45)
