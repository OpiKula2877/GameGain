extends Minigame
## Noční autobus: tabule nad řidičem chvíli předem ukáže zatáčku, brzdu nebo plyn. Kdo se včas švihem
## nezapře proti směru, kam to s ním hodí, letí na zem. Tři pády a konec. Od půlky si to řidič občas rozmyslí.
##
## Vstup: {way = "vlevo" | "vpravo" | "nahoru" | "dolu"}, počítá se první švih na každou výstrahu.
## Pohled: Rounds.view(), kde body jsou zbývající pády, state ("klid" | "varuje" | "hodi"), n (číslo výstrahy),
## falls, holds (kolikrát kdo ustál). PC navíc kind (co řidič dělá) a t (jak daleko je výstraha, 0 až 1),
## telefon jen answered.

const LIVES := 3
const SECONDS := 50.0
const SHOW_SECONDS := 3.0
## Kam se zapřít. V zatáčce doleva to hází doprava, při brzdě dopředu.
const RIGHT_WAY := {"vlevo": "vlevo", "vpravo": "vpravo", "brzda": "dolu", "plyn": "nahoru"}
const WARN_FIRST := 1.5
const WARN_LAST := 0.5
const CALM_FIRST := 1.0
const CALM_LAST := 0.35
const THROW := 0.75
## Švih, který po síti dorazil těsně po hodu, ještě platí.
const LATE := 0.13
const CHANGE_FROM := 18.0
const CHANGE := 0.28

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _state := "klid"
var _timer := 0.9
var _total := 0.9
var _kind := "vlevo"
var _n := 0
var _changes := false
var _judged := false
var _answers: Array[String] = ["", ""]
var _falls: Array[int] = [0, 0]
var _holds: Array[int] = [0, 0]


func _init() -> void:
	_rounds.scores = [LIVES, LIVES]


func info() -> Dictionary:
	return {id = "autobus", title = "Noční autobus", kind = "duel", maps = ["sidliste"], controls = ["svih"],
			rules = "Zatáčka: švihni do ní. Brzda: dolů. Plyn: nahoru. Tři pády a vystupuješ."}


func handle_input(player: int, data: Dictionary) -> void:
	var way: Variant = data.get("way")
	if not way is String or not way in RIGHT_WAY.values() or _answers[player] != "" or not _rounds.playing():
		return
	# Handicap: komu se pomáhá, tomu projde i o chlup pozdější švih.
	if _state == "varuje" or (_state == "hodi" and not _judged and THROW - _timer <= LATE + handicap[player]):
		_answers[player] = way


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.03))
		delta -= 0.03


func _advance(delta: float) -> void:
	_rounds.tick(delta)
	if not _rounds.playing():
		return
	_timer -= delta
	if _state == "varuje" and _changes and _timer < _total * 0.62:
		_changes = false
		_warn(_other_kind(), _total * 0.85)
	if _state == "hodi" and not _judged and THROW - _timer >= LATE + maxf(handicap[0], handicap[1]):
		_judge()
	if _timer > 0.0 or not _rounds.playing():
		return
	match _state:
		"klid":
			_changes = _rounds.played() > CHANGE_FROM and rng.randf() < CHANGE
			_warn(RIGHT_WAY.keys()[rng.randi() % 4], _pace(WARN_FIRST, WARN_LAST))
		"varuje":
			_enter("hodi", THROW)
			_judged = false
		_:
			_enter("klid", _pace(CALM_FIRST, CALM_LAST) * rng.randf_range(0.7, 1.4))


func _pace(first: float, last: float) -> float:
	return lerpf(first, last, clampf(_rounds.played() / (SECONDS - 6.0), 0.0, 1.0))


func _warn(kind: String, seconds: float) -> void:
	_kind = kind
	_n += 1
	_answers = ["", ""]
	_enter("varuje", seconds)


func _other_kind() -> String:
	var others: Array = RIGHT_WAY.keys().filter(func(k: String) -> bool: return k != _kind)
	return others[rng.randi() % others.size()]


func _enter(state: String, seconds: float) -> void:
	_state = state
	_timer = seconds
	_total = seconds


func _judge() -> void:
	_judged = true
	for p in 2:
		if _answers[p] == RIGHT_WAY[_kind]:
			_holds[p] += 1
		else:
			_falls[p] += 1
			_rounds.add(p, -1)
	if _rounds.scores.min() <= 0:
		_rounds.finish()


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.need = LIVES
	v.merge({state = _state, n = _n, falls = _falls.duplicate(), holds = _holds.duplicate()})
	if who == PC:
		v.kind = _kind
		v.t = clampf(1.0 - _timer / _total, 0.0, 1.0)
	else:
		v.answered = _answers[who] if _state != "klid" else ""
	return v


func result() -> Dictionary:
	return _rounds.result()
