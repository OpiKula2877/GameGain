extends Minigame
## Klepadlo: fleky sjíždějí po koberci a klepnout se má, když jsou v kruhu. Oba mají stejný rytmus,
## ten se zrychluje a občas dobu vynechá. Přesně 2 body, skoro 1, klepnutí do prázdna bod bere.
##
## Vstup: {tap = true}.
## Pohled: Rounds.view(), hits (počet klepnutí), grade (poslední známka: 2, 1, 0 vedle, -1 do prázdna),
## streak, finds (kolik ztracených věcí vypadlo). PC navíc time, beats [{n, at}] a done
## (pro každého hráče n -> známka).

const SECONDS := 30.0
const SHOW_SECONDS := 3.2
const PERFECT := 0.085
const GOOD := 0.17
## Klepnutí tak daleko od doby ji ještě spotřebuje.
const NEAR := 0.24
## Cesta z telefonu na PC.
const LAG := 0.04
## Jak dlouho předem je flek vidět.
const AHEAD := 1.7
const SLOWEST := 0.95
const FASTEST := 0.44
const SKIP := 0.17
## Po kolika přesných úderech za sebou něco vypadne a co to vynese.
const STREAK := 5
const FIND_POINTS := 3

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _beats: Array[float] = []
var _done: Array[Dictionary] = [{}, {}]
var _hits: Array[int] = [0, 0]
var _last: Array[int] = [0, 0]
var _streak: Array[int] = [0, 0]
var _finds: Array[int] = [0, 0]


func info() -> Dictionary:
	return {id = "klepadlo", title = "Klepadlo", kind = "duel", maps = ["sidliste"], controls = ["klepani"],
			rules = "Klepni, když je flek v kruhu. Pět přesných ran za sebou a z koberce něco vypadne."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var at := 1.5
	var rested := true
	while at < SECONDS - 0.4:
		_beats.append(at)
		var step := lerpf(SLOWEST, FASTEST, at / SECONDS)
		# Vynechaná doba nikdy dvakrát za sebou.
		rested = not rested and rng.randf() < SKIP
		at += step * (2.0 if rested else 1.0)


func handle_input(player: int, data: Dictionary) -> void:
	var tap: Variant = data.get("tap")
	if not (tap is bool and tap) or not _rounds.playing():
		return
	_hits[player] += 1
	var now := _rounds.played() - LAG
	var best := -1
	for n in _beats.size():
		var off := absf(_beats[n] - now)
		if off <= NEAR and not _done[player].has(n) and (best < 0 or off < absf(_beats[best] - now)):
			best = n
	if best < 0:
		_last[player] = -1
		_streak[player] = 0
		_rounds.add(player, -1)
		return
	var error := absf(_beats[best] - now) / (1.0 + handicap[player])
	_grade(player, best, 2 if error <= PERFECT else (1 if error <= GOOD else 0))


func _grade(p: int, n: int, grade: int) -> void:
	_done[p][n] = grade
	_last[p] = grade
	_rounds.add(p, grade)
	_streak[p] = _streak[p] + 1 if grade == 2 else 0
	if _streak[p] == STREAK:
		_streak[p] = 0
		_finds[p] += 1
		_rounds.add(p, FIND_POINTS)


func tick(delta: float) -> void:
	_rounds.tick(delta)
	if not _rounds.playing():
		return
	var now := _rounds.played() - LAG
	for p in 2:
		for n in _beats.size():
			if _beats[n] > now - NEAR:
				break
			if not _done[p].has(n):
				_done[p][n] = 0
				_last[p] = 0
				_streak[p] = 0


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.merge({hits = _hits.duplicate(), grade = _last.duplicate(), streak = _streak.duplicate(), finds = _finds.duplicate()})
	if who != PC:
		return v
	var now := _rounds.played()
	v.time = now
	v.beats = []
	if v.phase == "hra":
		for n in _beats.size():
			if _beats[n] > now - 0.6 and _beats[n] < now + AHEAD:
				v.beats.append({n = n, at = _beats[n]})
	v.done = [{}, {}]
	for p in 2:
		for b: Dictionary in v.beats:
			if _done[p].has(b.n):
				v.done[p][b.n] = _done[p][b.n]
	return v


func result() -> Dictionary:
	return _rounds.result()
