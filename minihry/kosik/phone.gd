extends PhoneGame
## Šest věcí na ťukání. Co jelo po pásu, telefon neví, stačí koukat na PC a pamatovat si.

const Logic := preload("res://minihry/kosik/logic.gd")

var _strip: RowStrip
var _pads := {}
## Hodiny ťukání: kolik ukázal první pohled kola a kdy na telefonu přišel.
var _clock_round := -1
var _clock_from := 0.0
var _clock_at := 0


func _build() -> void:
	_strip = RowStrip.new()
	add_child(_strip)
	var shelf := GridContainer.new()
	shelf.columns = 2
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf.add_theme_constant_override("h_separation", 10)
	shelf.add_theme_constant_override("v_separation", 8)
	add_child(shelf)
	for item in Logic.ITEMS:
		var pad := ItemPad.new(item)
		pad.enabled = false
		pad.tapped.connect(func(id: String) -> void: send({item = id, ms = _elapsed_ms()}))
		shelf.add_child(pad)
		_pads[item] = pad


func _elapsed_ms() -> int:
	return int(_clock_from * 1000.0) + Time.get_ticks_msec() - _clock_at


func _update(view: Dictionary) -> void:
	var typing: bool = view.phase == "vstup"
	if typing and _clock_round != view.round:
		_clock_round = view.round
		_clock_from = view.clock
		_clock_at = Time.get_ticks_msec()
	for pad: ItemPad in _pads.values():
		pad.color = color()
		pad.enabled = typing and view.state == "pise" and view.left > 0.0
	_strip.show_progress(view.length, view.right, view.state == "chyba", color())
	if news("state", [view.round, view.state]) and view.state != "pise":
		TouchControl.buzz(320 if view.state == "chyba" else 90)
	_tell(view)


func _tell(view: Dictionary) -> void:
	if view.phase == "konec":
		var lead := 1 if view.winner < 0 else (2 if view.winner == me else 0)
		say(["Prohra", "Remíza", "Výhra!"][lead], ["Příště s lístkem.", "Paměť i nohy stejné.", "Hlava jak sklad."][lead],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead])
	elif view.phase == "ukazka":
		say("Koukej na PC", "Věcí na pásu: %d. Pořadí si zapamatuj." % view.length)
	elif view.state == "chyba":
		say("Špatně", "Tohle si nikdo neobjednal." if view.right < view.length else "", Ui.ROSE)
	elif view.state == "hotovo":
		say("Sedí!", "Teď ať se potí soupeř.", Ui.LEAF)
	else:
		say("ŤUKEJ!", "Zbývá %d s" % ceili(view.left), color())
