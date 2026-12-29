extends Minigame
## Nákupní košík: na PC projede po pásu řada zboží, oba ji naťukají zpaměti. Kdo se splete, prohrává.
##
## Čas ťukání měří telefon: hodiny z prvního pohledu, ve kterém se smí ťukat, plus vlastní čas. Na
## rychlosti Wi-Fi tedy nezáleží. Věří se mu jen tolik, kolik se mohlo ztratit po cestě.
##
## Vstup: {item = druh zboží, ms = kolik ms od začátku ťukání}.
## Pohled: phase "ukazka" | "vstup" | "vysledek" | "konec", left, round, length.
## Telefon má navíc clock (s od začátku ťukání), right a state ("pise" | "hotovo" | "chyba") jen za
## sebe, ve výsledku i winner. Řada v něm není nikdy.
## PC má right, state a spent za oba, row, shown (zboží, které je zrovna u čtečky, nebo ""), index
## a belt (kolik věcí už čtečkou projelo, před první záporné).

const ITEMS: Array[String] = ["rohlik", "mleko", "salam", "papir", "energak", "banan"]
const LENGTHS: Array[int] = [4, 5, 6, 8]
const ITEM_SECONDS := 0.66
## Část doby, po kterou je věc u čtečky. Zbytek je mezera, ať jdou poznat dvě stejné za sebou.
const VISIBLE := 0.8
## Rozjezd pásu před první věcí, v prvním kole delší, a dojezd za poslední.
const LEAD := 1.2
const FIRST_LEAD := 2.8
const TAIL := 0.6
const SHOW_SECONDS := 2.6
const END_SECONDS := 3.2
## Klepnutí smí po síti dorazit až o tolik později.
const LATE := 0.35
## Menší rozdíl časů je remíza.
const SAME := 0.05

var _phase := "ukazka"
var _left := 0.0
var _clock := 0.0
var _round := 0
var _row: Array[String] = []
var _right: Array[int] = [0, 0]
var _state: Array[String] = ["pise", "pise"]
## Čas posledního klepnutí v tomhle kole.
var _last: Array[float] = [0.0, 0.0]
## Součet časů všech kol, rozhoduje při stejném výsledku.
var _spent: Array[float] = [0.0, 0.0]


func info() -> Dictionary:
	return {id = "kosik", title = "Nákupní košík", kind = "duel", controls = ["klepani"],
			rules = "Zapamatuj si zboží na pásu a naťukej ho ve stejném pořadí. Kdo se splete, končí."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_deal()


## Kolik vteřin je na naťukání řady.
static func limit(length: int) -> float:
	return 2.0 + 0.8 * length


func handle_input(player: int, data: Dictionary) -> void:
	var item: Variant = data.get("item")
	if _phase != "vstup" or _state[player] != "pise" or not item is String or not ITEMS.has(item):
		return
	var at := clampf(number(data, "ms", _clock * 1000.0) / 1000.0, _clock - LATE, _clock)
	at = maxf(at, _last[player])
	if at > limit(_row.size()):
		return
	_last[player] = at
	if item == _row[_right[player]]:
		_right[player] += 1
		if _right[player] == _row.size():
			_stop(player, "hotovo", at)
	else:
		_stop(player, "chyba", at)
	if not _state.has("pise"):
		_finish()


func tick(delta: float) -> void:
	_left -= delta
	if _phase == "vstup":
		_clock += delta
	if _left > 0.0:
		return
	match _phase:
		"ukazka":
			_phase = "vstup"
			_clock = 0.0
			_left = limit(_row.size()) + LATE
		"vstup":
			for p in 2:
				if _state[p] == "pise":
					_stop(p, "chyba", limit(_row.size()))
			_finish()
		"vysledek":
			if _state.has("chyba") or _round >= LENGTHS.size() - 1:
				_phase = "konec"
				_left = END_SECONDS
			else:
				_round += 1
				_deal()


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, round = _round, length = _row.size(),
			left = maxf(0.0, _left - (LATE if _phase == "vstup" else 0.0))}
	if who != PC:
		v.merge({clock = _clock, right = _right[who], state = _state[who]})
		if _phase == "konec":
			v.winner = _winner()
		return v
	var belt := _row.size() + (TAIL - _left) / ITEM_SECONDS if _phase == "ukazka" else 0.0
	var i := clampi(floori(belt), 0, _row.size() - 1)
	var scanned := _phase == "ukazka" and belt >= 0.0 and belt < _row.size()
	v.merge({right = _right.duplicate(), state = _state.duplicate(), spent = _spent.duplicate(), row = _row.duplicate(),
			belt = belt, index = i if scanned else -1, shown = _row[i] if scanned and belt - i < VISIBLE else ""})
	if _phase == "konec":
		v.winner = _winner()
	return v


func result() -> Dictionary:
	return {winner = _winner()} if _phase == "konec" and _left <= 0.0 else {}


func _winner() -> int:
	if _right[0] != _right[1]:
		return 0 if _right[0] > _right[1] else 1
	if absf(_spent[0] - _spent[1]) < SAME:
		return -1
	return 0 if _spent[0] < _spent[1] else 1


func _deal() -> void:
	_phase = "ukazka"
	_row.clear()
	for i in LENGTHS[_round]:
		var item := ITEMS[rng.randi() % ITEMS.size()]
		while i >= 2 and item == _row[i - 1] and item == _row[i - 2]:
			item = ITEMS[rng.randi() % ITEMS.size()]
		_row.append(item)
	_left = (FIRST_LEAD if _round == 0 else LEAD) + _row.size() * ITEM_SECONDS + TAIL
	_clock = 0.0
	_right = [0, 0]
	_state = ["pise", "pise"]
	_last = [0.0, 0.0]


func _stop(player: int, state: String, at: float) -> void:
	_state[player] = state
	_spent[player] += at


func _finish() -> void:
	_phase = "vysledek"
	_left = SHOW_SECONDS
