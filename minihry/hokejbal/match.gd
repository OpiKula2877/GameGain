class_name HokejbalMatch
extends RefCounted
## Zápas na góly a čistý čas. Při oslavě a vhazování čas stojí.
## Fáze jako v Rounds: "pripravit", "hra", "ukaz" (gól nebo závěr), "konec".

const FIRST_READY := 3.0
const NEXT_READY := 1.0
const GOAL_SECONDS := 1.9
const SHOW_SECONDS := 2.8

var phase := "pripravit"
var scores: Array[int] = [0, 0]
var last := -1
## Už se jen vyhlašuje.
var over := false

var _need: int
var _seconds: float
var _clock: float
var _left := FIRST_READY


func _init(need: int, seconds: float) -> void:
	_need = need
	_seconds = seconds
	_clock = seconds


func playing() -> bool:
	return phase == "hra"


## Vrátí "start", "vhazovani" (hra postaví hráče), "cas", "konec" nebo "".
func tick(delta: float) -> String:
	if phase == "hra":
		_clock = maxf(0.0, _clock - delta)
		if _clock > 0.0:
			return ""
		last = -1
		_close()
		return "cas"
	_left -= delta
	if _left > 0.0 or phase == "konec":
		return ""
	if phase == "pripravit":
		phase = "hra"
		return "start"
	if over:
		phase = "konec"
		return "konec"
	phase = "pripravit"
	_left = NEXT_READY
	last = -1
	return "vhazovani"


func goal(player: int) -> void:
	last = player
	scores[player] += 1
	if scores[player] >= _need:
		_close()
	else:
		phase = "ukaz"
		_left = GOAL_SECONDS


func _close() -> void:
	over = true
	phase = "ukaz"
	_left = SHOW_SECONDS


func leader() -> int:
	return -1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1)


func result() -> Dictionary:
	return {winner = leader()} if phase == "konec" else {}


## Stejné klíče jako Rounds.view(), aby s ním uměl základ scény i telefonu.
func view() -> Dictionary:
	return {phase = phase, round = scores[0] + scores[1], rounds = 1 if over else _need * 2 - 1, need = _need,
			scores = scores.duplicate(), last = last, over = over, left = _clock, total = _seconds,
			ready_in = maxf(0.0, _left) if phase == "pripravit" else 0.0}
