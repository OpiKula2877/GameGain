extends PhoneGame
## Stejná okna jako na fasádě, čtyři sloupce a šest pater.

const Logic := preload("res://minihry/okna/logic.gd")

var _pads: Array[WindowPad] = []


func _build() -> void:
	add_score()
	_score.custom_minimum_size.y = 66
	var house := GridContainer.new()
	house.columns = Logic.COLUMNS
	house.size_flags_vertical = Control.SIZE_EXPAND_FILL
	house.add_theme_constant_override("h_separation", 6)
	house.add_theme_constant_override("v_separation", 6)
	add_child(house)
	for i in Logic.COUNT:
		var pad := WindowPad.new(i)
		pad.tapped.connect(func(at: int, lit: int, ms: int) -> void: send({at = at, lit = lit, ms = ms}))
		house.add_child(pad)
		_pads.append(pad)


func _update(view: Dictionary) -> void:
	show_score({scores = view.scores, need = 0})
	var running: bool = view.ready_in <= 0.0 and not view.over
	for i in _pads.size():
		_pads[i].color = color()
		_pads[i].show_window(view.windows[i], view.blocked > 0.0 or not running)
	if news("scolds", view.scolds[me]):
		TouchControl.buzz(280)
	if view.over:
		var lead: int = signi(view.scores[me] - view.scores[1 - me])
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Aspoň se vyspíte.", "Půl domu na půl.", "Fasáda je vaše. I účet."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Klepej na světla, souseda nech spát.", Ui.CREAM)
	elif view.blocked > 0.0:
		say("Tma", "Tam nikdo nesvítí.", Ui.ROSE)
	else:
		say("KLEPEJ!", "", color())
