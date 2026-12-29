extends PhoneGame
## Kelímky v řadě jako na PC. Během míchání nemá telefon co ukázat, oči patří na stůl.

const Logic := preload("res://minihry/kelimky/logic.gd")
## Kdy po odhalení ukáže výsledek i telefon. PC zatím zvedá kelímek.
const TELL_AFTER := 1.0
## Pohled mohl odejít těsně před klepnutím. Když PC o tipu neví ani po téhle době, smí se klepnout znovu.
const LOST := 0.5

var _row: CupRow
var _left := 0.0
## Kolik času zbývalo při klepnutí, -1 když se neklepalo.
var _tapped_left := -1.0


func _build() -> void:
	add_score()
	_row = CupRow.new()
	_row.tapped.connect(func(at: int, ms: int) -> void:
		_tapped_left = _left
		send({at = at, ms = ms}))
	add_child(_row)


func _update(view: Dictionary) -> void:
	_left = view.left
	_row.color = color()
	var mine: int = view.get("mine", -1)
	if view.phase != "volba":
		_tapped_left = -1.0
	elif mine < 0 and _tapped_left >= 0.0 and _tapped_left - view.left < LOST and _tapped_left >= view.left:
		mine = _row.picked
	_row.show_cups(view.count, mine)
	_row.open(view.phase == "volba")
	var shown: bool = view.phase == "konec" or (view.phase == "odhaleni" and view.total - view.left >= TELL_AFTER)
	var scores: Array = view.scores.duplicate()
	if view.phase == "odhaleni" and not shown:
		for p in 2:
			scores[p] -= view.gain[p]
	show_score({scores = scores, need = 0})
	_row.reveal(view.right if shown else -1, view.guesses[1 - me] if shown else -1, Ui.PLAYER[1 - me])
	var fresh := news("shown", shown)
	match view.phase:
		"ukaz":
			say("Kolo %d z %d" % [view.round + 1, Logic.SWAPS.size()], "Na PC je vidět, kde je kulička.", Ui.CREAM)
		"michani":
			say("Oči na PC", "Míchá se. Mrkání na vlastní riziko.", Ui.CREAM)
		"volba":
			say("Zapsáno" if mine >= 0 else "KDE JE?", "Teď už to nezměníš." if mine >= 0 else "Rychlejší bere víc.", color())
		"odhaleni":
			_tell(view, shown)
		"konec":
			var lead: int = signi(view.scores[me] - view.scores[1 - me])
			say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Kapsy prázdné, oči taky.", "Podvodník bere všechno.", "Tomuhle oku nic neuteče."][lead + 1],
					[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	if fresh and shown and view.phase == "odhaleni":
		TouchControl.buzz(220 if view.gain[me] > 0 else 60)


func _tell(view: Dictionary, shown: bool) -> void:
	if not shown:
		say("Zvedá se…", "Teď se ukáže.", Ui.CREAM)
	elif view.gain[me] == 2:
		say("+2 body!", "Správně a rychleji.", Ui.LEAF)
	elif view.gain[me] == 1:
		say("+1 bod", "Druhý má rychlejší prst." if view.gain[1 - me] == 2 else "Správně.", Ui.LEAF)
	elif view.guesses[me] < 0:
		say("Bez tipu", "Kelímky nekoušou.", Ui.ROSE)
	else:
		say("Vedle", "Kulička byla jinde.", Ui.ROSE)
