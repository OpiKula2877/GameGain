extends Minigame
## Přetahovaná: střídavé klepání levá, pravá. Záporná pozice patří hráči 0.

const READY := 2.0
const SECONDS := 20.0
const EDGE := 100.0
const PULL := 2.0
const SHOW_SECONDS := 2.0

var _pos := 0.0
var _time := -READY
var _last: Array[String] = ["", ""]
var _over := -1.0


func info() -> Dictionary:
	return {id = "pretahovana", title = "Přetahovaná", kind = "duel", controls = ["klepani"],
			rules = "Klepej střídavě vlevo a vpravo, co nejrychleji. Kdo prohraje, končí v kaluži."}


func handle_input(player: int, data: Dictionary) -> void:
	var side: Variant = data.get("side")
	if _time < 0.0 or _over >= 0.0 or not side is String or side not in ["L", "P"] \
			or side == _last[player]:
		return
	_last[player] = side
	_pos += PULL * (1.0 + handicap[player]) * (-1.0 if player == 0 else 1.0)
	_pos = clampf(_pos, -EDGE, EDGE)
	if absf(_pos) >= EDGE:
		_over = 0.0


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	if _time >= SECONDS:
		_over = 0.0


func view_for(_who: int) -> Dictionary:
	return {pos = _pos, left = clampf(SECONDS - _time, 0.0, SECONDS),
			ready_in = maxf(0.0, -_time), over = _over >= 0.0}


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	return {winner = -1 if _pos == 0.0 else (0 if _pos < 0.0 else 1)}
