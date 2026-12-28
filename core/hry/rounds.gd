class_name Rounds
extends RefCounted
## Kola souboje nebo jedna hra na čas: příprava, hra, ukázka výsledku, konec.
## Fáze: "pripravit", "hra", "ukaz", "konec". Má pevný strop, takže skončí i bez dotyku.

## Příprava před druhým a dalším kolem je kratší.
const NEXT_READY := 1.5

var phase := "pripravit"
var index := 0
var scores: Array[int] = [0, 0]
## Kdo vyhrál poslední kolo, −1 nikdo.
var last := -1

var _need: int
var _most: int
var _seconds: float
var _show_seconds: float
var _ready_seconds: float
var _left: float
var _open := false


## need = na kolik vyhraných kol se hraje, 0 = odehrají se všechna a rozhodnou body.
func _init(need: int, most: int, seconds: float, show_seconds := 2.0, ready_seconds := 3.0) -> void:
	_need = need
	_most = most
	_seconds = seconds
	_show_seconds = show_seconds
	_ready_seconds = ready_seconds
	_left = ready_seconds


func playing() -> bool:
	return phase == "hra"


## Kolik sekund se už v tomhle kole hraje.
func played() -> float:
	return _seconds - _left if phase == "hra" else 0.0


## Vrátí, co se právě stalo: "start" (hraje se), "cas" (kolo skončilo stropem, bod se ještě smí dát),
## "kolo" (připravuje se další, hra uklidí hřiště), "konec" nebo "".
func tick(delta: float) -> String:
	_left -= delta
	if _left > 0.0 or phase == "konec":
		return ""
	match phase:
		"pripravit":
			phase = "hra"
			_left = _seconds
			_open = true
			return "start"
		"hra":
			_show()
			_open = true
			return "cas"
	if index + 1 >= _most or (_need > 0 and maxi(scores[0], scores[1]) >= _need):
		phase = "konec"
		return "konec"
	index += 1
	last = -1
	phase = "pripravit"
	_left = minf(NEXT_READY, _ready_seconds)
	return "kolo"


## Kolo vyhrál hráč, −1 = nikdo.
func win(player: int) -> void:
	if not _open:
		return
	last = player
	if player >= 0:
		scores[player] += 1
	_show()


## Body ve hře na čas.
func add(player: int, points := 1) -> void:
	if phase == "hra":
		scores[player] = maxi(0, scores[player] + points)


## Ukončí kolo dřív a body nechá být.
func finish() -> void:
	if phase == "hra":
		_show()


func _show() -> void:
	_open = false
	phase = "ukaz"
	_left = _show_seconds


func leader() -> int:
	return -1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1)


func result() -> Dictionary:
	return {winner = leader()} if phase == "konec" else {}


## Základ pohledu. Hra k němu přidá svoje: return rounds.view().merged({…}).
func view() -> Dictionary:
	return {phase = phase, round = index, rounds = _most, need = _need, scores = scores.duplicate(), last = last,
			left = clampf(_left, 0.0, _seconds) if phase == "hra" else (_seconds if phase == "pripravit" else 0.0),
			total = _seconds, ready_in = maxf(0.0, _left) if phase == "pripravit" else 0.0}
