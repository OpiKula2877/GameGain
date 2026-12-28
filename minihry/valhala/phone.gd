extends PhoneGame
## Dvě půlky na palce a nad nimi nejbližší schody. Telefon běží napřed a nečeká, až PC klepnutí
## potvrdí. Když se rozejdou, má pravdu PC.

const PER_FLOOR := 8
const FALL := 3
const STUN := 0.75
## Jak dlouho smí telefon věřit sám sobě bez potvrzení z PC.
const TRUST := 0.6

var _steps_view: StepsView
var _pads: Array[TapPad] = []
var _known := false
var _steps := {}
var _at := 0
var _falls := 0
var _stun := 0.0
var _running := false
var _rival := 0
var _seen_at := 0
var _doubt := 0.0


func _build() -> void:
	_steps_view = StepsView.new()
	add_child(_steps_view)
	var row := Ui.row(12)
	add_child(row)
	for side: String in ["L", "P"]:
		var pad := TapPad.new(side)
		pad.size_flags_vertical = Control.SIZE_FILL
		pad.custom_minimum_size.y = 260
		pad.tapped.connect(tap.bind(side))
		row.add_child(pad)
		_pads.append(pad)


## Klepnutí se projeví hned, PC dostane i číslo schodu, pro který platilo.
func tap(side: String) -> void:
	if not _running or _stun > 0.0 or not _steps.has(_at):
		return
	send({side = side, at = _at})
	if side == _steps[_at]:
		_at += 1
		TouchControl.buzz(12)
	else:
		_at = maxi(_at / PER_FLOOR * PER_FLOOR, _at - FALL)
		_falls += 1
		_stun = STUN
		TouchControl.buzz(220)
	_refresh()


func _update(view: Dictionary) -> void:
	_rival = view.at[1 - me]
	_running = view.ready_in <= 0.0 and not view.over
	for i in (view.next as String).length():
		_steps[int(view.at[me]) + i] = view.next[i]
	_agree(view)
	for pad in _pads:
		pad.color = color()
		pad.enabled = _running
	_steps_view.color = color()
	_refresh()
	_headline(view)


## Srovná vlastní odhad s tím, co ví PC.
func _agree(view: Dictionary) -> void:
	var at: int = view.at[me]
	var falls: int = view.falls[me]
	if at != _seen_at:
		_seen_at = at
		_doubt = 0.0
	if not _known or falls > _falls or at > _at or view.over or _doubt > TRUST:
		_known = true
		_at = at
		_falls = falls
		_stun = view.stun[me]
	elif falls == _falls:
		_stun = view.stun[me]
	if at == _at and falls == _falls:
		_doubt = 0.0


func _process(delta: float) -> void:
	if _at != _seen_at:
		_doubt += delta
	if _stun > 0.0:
		_stun = maxf(0.0, _stun - delta)
		if _stun == 0.0:
			_refresh()


func _refresh() -> void:
	_steps_view.show_steps(_steps, _at, _rival, _stun > 0.0)


func _headline(view: Dictionary) -> void:
	if view.over:
		var lead: int = signi(view.at[me] - view.at[1 - me])
		if view.gate == me:
			say("Otevřeno!", "Voní to až na telefon.", Ui.LEAF)
		elif view.gate >= 0:
			say("Zavřeno", "Uvnitř už někdo hoduje.", Ui.ROSE)
		else:
			say(["Prohra", "Remíza", "Výhra!"][lead + 1], "Brány ani nevrzly.", [Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Klepej tu stranu, kde je schod.", Ui.CREAM)
	elif _stun > 0.0:
		say("Au.", "Schod byl na druhé straně.", Ui.ROSE)
	else:
		say("%d schodů" % (80 - _at) if _at < 76 else "Už jen kousek!", "", color())
