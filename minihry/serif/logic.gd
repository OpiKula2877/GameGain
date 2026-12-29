extends Minigame
## Šerif: kdo dřív klepne po pravém povelu. Reakci měří telefon od vykreslení povelu.

const FAKES: Array[String] = ["TEĎKA NE", "TEĎ?", "TED BUNDY", "LEĎ"]
const MIN_MS := 100
const FAKE_SECONDS := 1.1
const SECOND_SHOT := 1.5
const NO_SHOT := 3.0
const FOUL_GRACE := 0.4
const SHOW_SECONDS := 2.2
const MAX_ROUNDS := 12

var _need := 3
var _score: Array[int] = [0, 0]
var _round := 0
var _phase := "cekani"
var _timer := 0.0
var _fakes_left := 0
var _cue := {}
var _next_id := 1
var _real_id := 0
var _fake_ids: Array[int] = []
var _ms: Array[int] = [0, 0]
var _foul: Array[bool] = [false, false]
## Čas do vyhodnocení po prvním výstřelu nebo přešlapu, -1 když neběží.
var _decide := -1.0
var _message := ""


func info() -> Dictionary:
	return {id = "serif", title = "Šerif", kind = "duel", controls = ["klepani"],
			rules = "Klepni, až se objeví TEĎ. Falešné povely jsou past. Kdo klepne brzy, prohrává kolo."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_need = memory.get("rounds", 3)
	_start_round()


func is_real(cue: int) -> bool:
	return cue == _real_id


func handle_input(player: int, data: Dictionary) -> void:
	if _phase not in ["cekani", "falesny", "pravy"] or int(number(data, "round", -1)) != _round:
		return
	if _ms[player] > 0 or _foul[player]:
		return
	var cue := int(number(data, "cue", -1))
	var ms := int(number(data, "ms", 0))
	if _phase == "pravy" and cue == _real_id and ms >= MIN_MS:
		_ms[player] = ms
		if _decide < 0.0:
			_decide = SECOND_SHOT
	elif cue == 0 or cue == _real_id or _fake_ids.has(cue):
		_foul[player] = true
		_decide = FOUL_GRACE if _decide < 0.0 else minf(_decide, FOUL_GRACE)


func tick(delta: float) -> void:
	if _phase == "konec":
		return
	_timer -= delta
	if _phase == "vyhodnoceni":
		if _timer <= 0.0:
			_start_round()
		return
	if _decide >= 0.0:
		_decide -= delta
		if _decide <= 0.0 or (_ms[0] > 0 and _ms[1] > 0):
			_evaluate()
			return
	if _timer > 0.0:
		return
	match _phase:
		"cekani":
			_show_cue()
		"falesny":
			_cue = {}
			_wait_for_cue()
		"pravy":
			if _decide < 0.0:
				_end_round(-1, "Nikdo nestřílel. I duel vás nudí.")


func view_for(_who: int) -> Dictionary:
	return {phase = _phase, round = _round, cue = _cue, score = _score.duplicate(),
			need = _need, message = _message}


func result() -> Dictionary:
	if _phase != "konec":
		return {}
	if _score[0] == _score[1]:
		return {winner = -1}
	return {winner = 0 if _score[0] > _score[1] else 1}


func _start_round() -> void:
	if _score.max() >= _need or _round >= MAX_ROUNDS:
		_phase = "konec"
		return
	_round += 1
	_ms = [0, 0]
	_foul = [false, false]
	_decide = -1.0
	_message = ""
	_cue = {}
	_real_id = 0
	_fake_ids.clear()
	_fakes_left = rng.randi_range(0, 3)
	_wait_for_cue()


func _wait_for_cue() -> void:
	_phase = "cekani"
	_timer = rng.randf_range(1.0, 3.0)


func _show_cue() -> void:
	var id := _next_id
	_next_id += 1
	if _fakes_left > 0:
		_fakes_left -= 1
		_fake_ids.append(id)
		_phase = "falesny"
		_timer = FAKE_SECONDS
		_cue = {id = id, text = FAKES[rng.randi() % FAKES.size()], green = rng.randf() < 0.5}
	else:
		_real_id = id
		_phase = "pravy"
		_timer = NO_SHOT
		_cue = {id = id, text = "TEĎ", green = true}


func _evaluate() -> void:
	if _foul[0] and _foul[1]:
		_end_round(-1, "Oba přešlap. Kolo se opakuje.")
	elif _foul[0] or _foul[1]:
		_end_round(1 if _foul[0] else 0, "Předčasný výstřel. To se stává.")
	elif _ms[0] == 0 or _ms[1] == 0:
		_end_round(0 if _ms[0] > 0 else 1, "Druhý ještě hledá pouzdro.")
	else:
		var a := _ms[0] * (1.0 - handicap[0])
		var b := _ms[1] * (1.0 - handicap[1])
		_end_round(-1 if a == b else (0 if a < b else 1), "%d ms proti %d ms" % [_ms[0], _ms[1]])


func _end_round(winner: int, message: String) -> void:
	if winner >= 0:
		_score[winner] += 1
	_message = message
	_cue = {}
	_phase = "vyhodnoceni"
	_timer = SHOW_SECONDS
