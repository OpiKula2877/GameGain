extends PhoneGame
## Jedno velké tlačítko. Zapalovač se drží, dokud hráč v hlavě nenapočítá do zadaného času.
## Délku stisku měří telefon. Po puštění mlčí, aby druhý nic nepoznal.

const Logic := preload("res://minihry/ohnostroj/logic.gd")

var _fuse: FuseButton
var _presses := 0
## Za kolik ms přišla odpověď na poslední stisk, záporné = ještě nepřišla.
var _echo := -1


func _build() -> void:
	_fuse = FuseButton.new()
	_fuse.rounds = Logic.ROUNDS
	_fuse.pressed_down.connect(_on_pressed)
	_fuse.let_go.connect(func(ms: int) -> void: send({hold = false, ms = ms, echo = maxi(_echo, 0)}))
	_fuse.dropped.connect(func() -> void: send({hold = false}))
	add_child(_fuse)


func _on_pressed() -> void:
	_presses += 1
	_echo = -1
	send({hold = true, press = _presses})


func _update(view: Dictionary) -> void:
	if _echo < 0 and _fuse.is_held() and view.heard == _presses and view.mine == "drzi":
		_echo = _fuse.held_ms()
	_fuse.color = color()
	_fuse.picture = "vec_svetlice_%d" % me
	_fuse.target = Logic.seconds(view.target)
	_fuse.history = view.history
	match view.phase:
		"drzeni":
			_tell_waiting(view)
		"hori":
			if view.mine == "pusteno":
				say("Hotovo", "Tvař se, že nic.", Ui.MUTED)
			else:
				say("Hoří!", "Počítej a pusť.", color())
		_:
			_tell_result(view)
	if news("phase", view.phase) and view.phase == "vysledek":
		TouchControl.buzz(220 if view.history[-1] else 60)
	if news("relit", view.relit):
		TouchControl.buzz(90)


func _tell_waiting(view: Dictionary) -> void:
	if view.mine == "drzi":
		say("Drž!", "Čeká se na druhého.", color())
	elif _fuse.is_held() and _echo >= 0:
		say("Pusť", "A chyť to znovu.", Ui.ROSE)
	else:
		say("Podrž", "Oba naráz.")


func _tell_result(view: Dictionary) -> void:
	var good: bool = view.history[-1]
	var mine: float = view.released[me]
	var other: float = view.released[1 - me]
	var times := "Já %s, druhý %s" % [Logic.seconds(mine), Logic.seconds(other)]
	if mine < 0.0 or other < 0.0:
		times = "Nikdo nepustil." if mine == other else ("Druhý drží pořád." if mine >= 0.0 else "Drží se to moc dlouho.")
	if view.phase == "konec":
		good = view.matches >= Logic.NEED
		say("Nádhera!" if good else "Tma tmoucí", "Shody: %d, potřeba %d" % [view.matches, Logic.NEED], Ui.LEAF if good else Ui.ROSE)
	else:
		say("Prásk!" if good else "Do kontejneru", times, Ui.LEAF if good else Ui.ROSE)
