extends Minigame
## Ohňostroj: oba drží odpalovač a mají ho pustit ve stejnou chvíli, zhruba v zadaném čase.
## Doutnák chytne, až drží oba. Hodiny po chvíli zhasnou, dál se počítá v hlavě.
##
## Délku stisku měří telefon od vlastního stisku po vlastní puštění. Odečte se od ní čekání na
## druhého a cesta stisku po síti (polovina doby, za kterou telefon uviděl odpověď na stisk).
## Na rychlosti Wi-Fi tedy nezáleží.
##
## Vstup: {hold = true, press = pořadí stisku}, {hold = false, ms = délka stisku, echo = za kolik ms
## přišla odpověď na stisk}. {hold = false} bez ms je klid: prst nezvedl hráč, ale pauza nebo výpadek.
## Takové kolo se zapálí znovu.
##
## Pohled: phase "drzeni" | "hori" | "vysledek" | "konec", left (při hoření 0, čas se neprozrazuje),
## round, matches, history (true = shoda), target (s), clock (uplynulý čas, po zhasnutí -1), holding,
## relit (kolikrát se zapalovalo znovu), ve výsledku released [čas, čas] (-1 = nepuštěno).
## Na telefonu mine ("ceka" | "drzi" | "pusteno") a heard (pořadí posledního stisku, který dorazil).
## Kdo už pustil, se během hoření nikde neukazuje.

const ROUNDS := 5
const NEED := 3
const TARGET_MIN := 4.0
const TARGET_MAX := 7.5
const CLOCK_SECONDS := 2.0
const TOGETHER := 0.4
const FROM_TARGET := 2.0
const HOLD_SECONDS := 5.0
const SHOW_SECONDS := 3.0
const END := 4.0
## Zpráva o puštění smí po síti dorazit až o tolik později.
const LATE := 0.5
## Kratší hoření je škubnutí prstem, ne pokus.
const TWITCH := 0.3
## Po téhle době už se další kolo nezapaluje.
const LIMIT := 70.0

var _phase := "drzeni"
var _left := HOLD_SECONDS
var _time := 0.0
var _round := 0
var _history: Array[bool] = []
var _target := 5.0
var _lit := 0.0
var _relit := 0
var _holding: Array[bool] = [false, false]
var _pressed: Array[float] = [0.0, 0.0]
var _heard: Array[int] = [0, 0]
var _released: Array[float] = [-1.0, -1.0]


func info() -> Dictionary:
	return {id = "ohnostroj", title = "Ohňostroj", kind = "coop", controls = ["podrzeni"],
			rules = "Oba podržte a pusťte ve stejnou chvíli, zhruba v zadaném čase. Na cizí prst se nekouká. Stačí 3 rakety z 5."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_deal()


func handle_input(player: int, data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not hold is bool:
		return
	if hold:
		if _phase == "drzeni" and not _holding[player]:
			_press(player, int(number(data, "press", 0.0)))
	elif _phase == "drzeni":
		_holding[player] = false
	elif _phase == "hori" and _holding[player]:
		_let_go(player, data)


func tick(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		"drzeni", "hori":
			_finish()
		"vysledek":
			if _matches() >= NEED or _history.count(false) > ROUNDS - NEED or _time > LIMIT:
				_phase = "konec"
				_left = END
			else:
				_round += 1
				_deal()


func view_for(who: int) -> Dictionary:
	var burned := _time - _lit
	var v := {phase = _phase, left = maxf(0.0, _left) if _phase != "hori" else 0.0, round = _round, matches = _matches(),
			history = _history.duplicate(), target = _target, relit = _relit,
			clock = 0.0 if _phase == "drzeni" else (burned if _phase == "hori" and burned <= CLOCK_SECONDS else -1.0),
			holding = _holding.duplicate() if _phase == "drzeni" else [true, true]}
	if who != PC:
		v.mine = "pusteno" if _released[who] >= 0.0 else ("drzi" if _holding[who] else "ceka")
		v.heard = _heard[who]
	if _phase == "vysledek" or _phase == "konec":
		v.released = _released.duplicate()
	return v


func result() -> Dictionary:
	return {success = _matches() >= NEED} if _phase == "konec" and _left <= 0.0 else {}


static func seconds(value: float) -> String:
	return ("%.1f s" % value).replace(".", ",")


## Rozdíl na setiny, aby 0,43 nevypadalo jako povolených 0,4.
static func exact(value: float) -> String:
	return ("%.2f s" % value).replace(".", ",")


func _matches() -> int:
	return _history.count(true)


func _deal() -> void:
	_phase = "drzeni"
	_left = HOLD_SECONDS
	_target = snappedf(rng.randf_range(TARGET_MIN, TARGET_MAX), 0.5)
	_holding = [false, false]
	_released = [-1.0, -1.0]


func _press(player: int, number_of_press: int) -> void:
	_holding[player] = true
	_pressed[player] = _time
	_heard[player] = number_of_press
	if not _holding.has(false):
		_phase = "hori"
		_lit = _time
		_left = _target + FROM_TARGET + LATE


func _let_go(player: int, data: Dictionary) -> void:
	var held := number(data, "ms", -1.0) / 1000.0
	var travel := clampf(number(data, "echo", 0.0) / 1000.0, 0.0, LATE * 2.0) / 2.0
	var burned := _time - _lit
	# Telefonu se věří jen tolik, kolik se mohlo ztratit po cestě.
	var at := clampf(held - (_lit - _pressed[player]) - travel, burned - LATE, burned)
	if held < 0.0 or at < TWITCH:
		_light_again()
		return
	_released[player] = at
	_holding[player] = false
	if _released.min() >= 0.0:
		_finish()


## Prst nezvedl hráč, nebo se jen škublo. Kolo se opakuje s novým časem, dokud na to je čas.
func _light_again() -> void:
	if _time > LIMIT:
		_finish()
		return
	_relit += 1
	_deal()


func _finish() -> void:
	_history.append(_released.min() >= 0.0 and absf(_released[0] - _released[1]) <= TOGETHER \
			and absf(_released[0] - _target) <= FROM_TARGET and absf(_released[1] - _target) <= FROM_TARGET)
	_phase = "vysledek"
	_left = SHOW_SECONDS
