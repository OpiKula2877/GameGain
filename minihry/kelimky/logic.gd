extends Minigame
## Kelímky: podvodník míchá, oba tipují, kde je míček. Správně 1 bod, rychlejší ze dvou správných 2.
##
## Vstup: {at = místo zleva, ms = reakce naměřená telefonem}, konečné.
## Pohled: phase "ukaz" | "michani" | "volba" | "odhaleni" | "konec", left, total (délka fáze),
## round (0 až 4), count, scores, answered, na telefonu mine po volbě. Od odhalení right (správné
## místo), guesses, times (reakce, -1 = bez volby) a gain (body za kolo).
## PC má navíc order (order[místo] = číslo kelímku), swap {a, b, t = 0 až 1}, když se zrovna
## prohazují místa a a b, a v ukázce a od odhalení ball (číslo kelímku s míčkem).

const SWAPS: Array[int] = [4, 6, 8, 8, 10]
const CUPS: Array[int] = [3, 3, 3, 4, 4]
const SWAP_SECONDS: Array[float] = [0.55, 0.45, 0.36, 0.34, 0.28]
const FIRST_SHOW := 3.2
const SHOW_BALL := 2.0
const GUESS_SECONDS := 3.5
const REVEAL_SECONDS := 2.6
const END := 3.0
## Cesta po síti tam a zpátky, kterou telefonu ještě uznáme.
const TRIP := 0.3
## Menší rozdíl v reakci je remíza, bod navíc nemá nikdo.
const SAME := 0.01

var _phase := "ukaz"
var _left := FIRST_SHOW
var _total := FIRST_SHOW
var _round := 0
var _order: Array[int] = []
var _ball := 0
var _swaps_left := 0
var _swap: Array[int] = []
var _swap_t := 0.0
var _guess: Array[int] = [-1, -1]
var _took: Array[float] = [-1.0, -1.0]
var _gain: Array[int] = [0, 0]
var _scores: Array[int] = [0, 0]


func info() -> Dictionary:
	return {id = "kelimky", title = "Kelímky", kind = "duel", controls = ["vyber"],
			rules = "Sleduj kelímek s míčkem a klepni na něj. Při dvou správných má víc ten rychlejší."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_deal()
	_enter("ukaz", FIRST_SHOW)


func handle_input(player: int, data: Dictionary) -> void:
	var at: Variant = data.get("at")
	if _phase != "volba" or _guess[player] >= 0 or not at is int or at < 0 or at >= _order.size():
		return
	_guess[player] = at
	_took[player] = _reaction(data)
	if not _guess.has(-1):
		_reveal()


func tick(delta: float) -> void:
	if _phase == "michani":
		_shuffle(delta)
		return
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		"ukaz":
			_phase = "michani"
			_pick_swap()
		"volba":
			_reveal()
		"odhaleni":
			if _round + 1 >= SWAPS.size():
				_enter("konec", END)
			else:
				_round += 1
				_deal()


func _enter(phase: String, seconds: float) -> void:
	_phase = phase
	_left = seconds
	_total = seconds


## Hráč reaguje na PC, ale hodiny telefonu se rozběhnou, až když k němu dojde pohled, a klepnutí
## pak jde ještě zpátky. Rozdíl mezi příchodem a naměřeným časem je celá cesta, půlka z ní se odečte.
func _reaction(data: Dictionary) -> float:
	var arrived := _total - _left
	var measured := clampf(number(data, "ms", arrived * 1000.0) / 1000.0, 0.0, arrived)
	return maxf((arrived + measured) / 2.0, arrived - TRIP / 2.0)


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, left = maxf(0.0, _left), total = _total, round = _round,
			count = _order.size(), scores = _scores.duplicate(), answered = [_guess[0] >= 0, _guess[1] >= 0]}
	var shown := _phase == "odhaleni" or _phase == "konec"
	if shown:
		v.right = _order.find(_ball)
		v.guesses = _guess.duplicate()
		v.times = _took.duplicate()
		v.gain = _gain.duplicate()
	if who == PC:
		v.order = _order.duplicate()
		if shown or _phase == "ukaz":
			v.ball = _ball
		if _phase == "michani":
			v.swap = {a = _swap[0], b = _swap[1], t = _swap_t}
	elif _guess[who] >= 0:
		v.mine = _guess[who]
	return v


func result() -> Dictionary:
	if _phase != "konec" or _left > 0.0:
		return {}
	return {winner = -1 if _scores[0] == _scores[1] else (0 if _scores[0] > _scores[1] else 1)}


func _deal() -> void:
	_enter("ukaz", SHOW_BALL)
	_order.assign(range(CUPS[_round]))
	_ball = rng.randi() % _order.size()
	_swaps_left = SWAPS[_round]
	_swap.clear()
	_guess = [-1, -1]
	_took = [-1.0, -1.0]
	_gain = [0, 0]


func _shuffle(delta: float) -> void:
	_swap_t += delta / SWAP_SECONDS[_round]
	if _swap_t < 1.0:
		return
	var x := _order[_swap[0]]
	_order[_swap[0]] = _order[_swap[1]]
	_order[_swap[1]] = x
	_swaps_left -= 1
	if _swaps_left > 0:
		_pick_swap()
	else:
		_enter("volba", GUESS_SECONDS)


## Aspoň každé druhé prohození hýbe míčkem, stejná dvojice nejde dvakrát po sobě. Poslední
## prohození nevrátí všechno na začátek.
func _pick_swap() -> void:
	var ball_at := _order.find(_ball)
	var before := _swap.duplicate()
	while true:
		var a := rng.randi() % _order.size()
		var b := rng.randi() % _order.size()
		if a >= b or [a, b] == before or (_swaps_left % 2 == 0 and ball_at != a and ball_at != b):
			continue
		if _swaps_left == 1 and _sorted_after(a, b):
			continue
		_swap = [a, b]
		_swap_t = 0.0
		return


func _sorted_after(a: int, b: int) -> bool:
	var after := _order.duplicate()
	after[a] = _order[b]
	after[b] = _order[a]
	return after == range(after.size())


func _reveal() -> void:
	_enter("odhaleni", REVEAL_SECONDS)
	var right := _order.find(_ball)
	for p in 2:
		if _guess[p] == right:
			var faster := _guess[1 - p] == right and _took[p] < _took[1 - p] - SAME
			_gain[p] = 2 if faster else 1
			_scores[p] += _gain[p]
