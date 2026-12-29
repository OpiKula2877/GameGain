extends Activity
## Runy: kámen rozsvítí řadu run a hráč ji zopakuje. Řady mají 3, 4 a 5 run, za správnou je bod.
##
## Vstup: {rune = 0 až 5}.
## Pohled: row (0 až 2), length, lit (svítící runa nebo -1), index (kolikátá svítí), input (je řada
## na hráči), entered, last {rune, right}. Celá řada v pohledu není.

const RUNES := 6
const LENGTHS: Array[int] = [3, 4, 5]
const LIT_SECONDS := 0.36
const DARK_SECONDS := 0.09
const PAUSE := 0.5

var _runes: Array[int] = []
var _row := 0
var _time := 0.0
var _entered := 0
var _last := {}


func info() -> Dictionary:
	return {id = "runy", title = "Runy", kind = "solo", maps = ["valhala"], controls = ["vyber"],
			rules = "Zapamatuj si řadu run a naťukej ji. Za každou ze tří řad je bod."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_deal()


func _seconds() -> float:
	return 16.0


func _play(data: Dictionary) -> void:
	var rune: Variant = data.get("rune")
	if not _is_input() or not rune is int or rune < 0 or rune >= RUNES:
		return
	var right: bool = rune == _runes[_entered]
	_last = {rune = rune, right = right}
	_entered += 1
	if right and _entered < _runes.size():
		return
	if right:
		points += 1
	_row += 1
	if _row >= LENGTHS.size():
		_row = LENGTHS.size() - 1
		finish(points)
	else:
		_deal()


func _step(delta: float) -> void:
	_time += delta


func _deal() -> void:
	_runes.clear()
	for i in LENGTHS[_row]:
		var rune := rng.randi() % RUNES
		while i > 0 and rune == _runes[-1]:
			rune = rng.randi() % RUNES
		_runes.append(rune)
	_time = -PAUSE
	_entered = 0


func _index() -> int:
	return floori(_time / (LIT_SECONDS + DARK_SECONDS)) if _time >= 0.0 else -1


func _is_input() -> bool:
	return phase == "hra" and _index() >= _runes.size()


func _scene(_who: int) -> Dictionary:
	var i := _index()
	var on := phase == "hra" and i >= 0 and i < _runes.size() \
			and fmod(_time, LIT_SECONDS + DARK_SECONDS) < LIT_SECONDS
	return {row = _row, length = _runes.size(), lit = _runes[i] if on else -1, index = i if on else -1,
			input = _is_input(), entered = _entered, last = _last.duplicate()}
