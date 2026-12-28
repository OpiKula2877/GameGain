extends Minigame
## Okna: oba loví stejná rozsvícená okna. Kdo klepne první, má okno ve své barvě.
##
## Reakci měří telefon od vykreslení, takže nerozhoduje, čí klepnutí šlo po síti rychleji. Po prvním
## klepnutí se na soupeřovo chvilku čeká a okno má ten s kratším časem.
##
## Vstup: {at = číslo okna, lit = kolikáté rozsvícení telefon ukazoval (0 je tma), ms = reakce}.
## Okna jdou po řádcích odshora, COLUMNS v řádku.
## Pohled: ready_in, left, scores, windows [{kind = "" | "svetlo" | "zlate" | "soused", lit, owner, left}],
## scolds (kolikrát kdo naštval souseda), over, na telefonu i blocked (kolik sekund se čeká po klepnutí
## do tmy).

const READY := 3.0
const SECONDS := 35.0
const SHOW_SECONDS := 2.6
const COLUMNS := 4
const ROWS := 6
const COUNT := COLUMNS * ROWS
const POINTS := {svetlo = 1, zlate = 3, soused = -1}
const BLOCK := 0.45
## Tak dlouho se po prvním klepnutí čeká na druhé.
const DUEL := 0.15
## Klepnutí včas smí po síti přijít až tak pozdě po zhasnutí.
const LATE := 0.25
## Klepnutí do okna, které zhaslo teprve teď, není mačkání naslepo.
const FRESH := 0.5

var _time := -READY
var _scores: Array[int] = [0, 0]
var _windows: Array[Dictionary] = []
var _blocked: Array[float] = [0.0, 0.0]
var _scolds: Array[int] = [0, 0]
var _next_in := 0.0
var _lit := 0
var _over := -1.0


func info() -> Dictionary:
	return {id = "okna", title = "Okna", kind = "duel", controls = ["klepani"],
			rules = "Klepej na rozsvícená okna dřív než soupeř. Naštvaný soused bod bere."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for i in COUNT:
		# claims jsou reakce hráčů v sekundách, záporná znamená, že hráč neklepl. wait je čekání na druhého.
		_windows.append({kind = "", lit = 0, owner = -1, left = 0.0, life = 0.0, age = 0.0,
				claims = [-1.0, -1.0], wait = -1.0})


func handle_input(player: int, data: Dictionary) -> void:
	var at: Variant = data.get("at")
	var lit: Variant = data.get("lit")
	if _time < 0.0 or _over >= 0.0 or _blocked[player] > 0.0 or not lit is int \
			or not at is int or at < 0 or at >= COUNT:
		return
	var w := _windows[at]
	if lit == 0:
		if not _shines(w) and w.age > FRESH:
			_blocked[player] = BLOCK
		return
	if lit != w.lit or w.kind == "" or w.claims[player] >= 0.0:
		return
	var took := maxf(0.0, number(data, "ms", 0.0) / 1000.0) + _delay(player)
	if took > w.life:
		return
	if w.kind == "soused":
		_scores[player] = maxi(0, _scores[player] + POINTS.soused)
		_scolds[player] += 1
		_put_out(w, -1)
		return
	w.claims[player] = took
	if w.claims[1 - player] >= 0.0:
		_award(w)
	else:
		w.wait = DUEL


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	if _time < 0.0:
		return
	for p in 2:
		_blocked[p] = maxf(0.0, _blocked[p] - delta)
	for w in _windows:
		_age(w, delta)
	_next_in -= delta
	if _next_in <= 0.0:
		_light()
	if _time >= SECONDS:
		_over = 0.0
		for w in _windows:
			if w.wait >= 0.0:
				_award(w)


func view_for(who: int) -> Dictionary:
	var windows: Array[Dictionary] = []
	for w in _windows:
		var seen: bool = _shines(w) and w.age >= _delay(who)
		windows.append({kind = w.kind if seen else "", lit = w.lit if seen else 0, owner = w.owner, left = maxf(0.0, w.left)})
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			scores = _scores.duplicate(), windows = windows, scolds = _scolds.duplicate(), over = _over >= 0.0}
	if who != PC:
		v.blocked = _blocked[who]
	return v


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	return {winner = -1 if _scores[0] == _scores[1] else (0 if _scores[0] > _scores[1] else 1)}


## Kdo má výhodu, vidí okno o zlomek sekundy dřív než soupeř.
func _delay(who: int) -> float:
	return handicap[1 - who] if who != PC else 0.0


func _shines(w: Dictionary) -> bool:
	return w.kind != "" and w.left > 0.0


func _age(w: Dictionary, delta: float) -> void:
	w.age += delta
	if w.kind == "":
		return
	w.left -= delta
	if w.wait >= 0.0:
		w.wait -= delta
		if w.wait < 0.0:
			_award(w)
	elif w.left <= -LATE:
		_put_out(w, -1)


func _award(w: Dictionary) -> void:
	var a: float = w.claims[0]
	var b: float = w.claims[1]
	var winner := 0 if b < 0.0 or (a >= 0.0 and a < b) else 1
	if a == b:
		winner = rng.randi() % 2
	_scores[winner] += POINTS[w.kind]
	_put_out(w, winner)


func _put_out(w: Dictionary, owner: int) -> void:
	w.merge({kind = "", owner = owner, age = 0.0, left = 0.0, claims = [-1.0, -1.0], wait = -1.0}, true)


func _light() -> void:
	var pace := clampf(_time / SECONDS, 0.0, 1.0)
	_next_in = lerpf(0.65, 0.34, pace) * rng.randf_range(0.8, 1.2)
	var dark: Array[int] = []
	for i in COUNT:
		if _windows[i].kind == "" and _windows[i].age > 0.6:
			dark.append(i)
	if dark.is_empty():
		return
	_lit += 1
	var kind := "svetlo"
	if _lit % 13 == 0:
		kind = "zlate"
	elif _lit > 3 and rng.randf() < 0.2:
		kind = "soused"
	var life := lerpf(2.0, 1.3, pace)
	_windows[dark[rng.randi() % dark.size()]].merge({kind = kind, lit = _lit, owner = -1, age = 0.0,
			left = life, life = life}, true)
