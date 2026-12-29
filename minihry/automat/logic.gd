extends Activity
## Automat: tři válce, každé klepnutí zastaví další zleva na nejbližším symbolu.
##
## Vstup: {tap = true}.
## Pohled: strips (pořadí symbolů na válcích), pos (místo na válci), stopped (symbol nebo -1), crown.

const SYMBOLS := 6
const CROWN := 5
const SPEED: Array[float] = [4.0, 5.0, 6.0]

var _strips: Array = []
var _pos: Array[float] = [0.0, 0.0, 0.0]
var _stopped: Array[int] = [-1, -1, -1]


func info() -> Dictionary:
	return {id = "automat", title = "Automat", kind = "solo", maps = ["sidliste"], controls = ["klepani"],
			rules = "Klepnutím zastav válec. Dva stejné symboly 1 bod, tři 2 body, tři koruny 3 body."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for i in 3:
		var strip: Array[int] = []
		for s in SYMBOLS:
			strip.insert(rng.randi() % (strip.size() + 1), s)
		_strips.append(strip)
		_pos[i] = rng.randf() * SYMBOLS


func _seconds() -> float:
	return 14.0


func _play(data: Dictionary) -> void:
	var reel := _stopped.find(-1)
	var tap: Variant = data.get("tap")
	if not (tap is bool and tap) or reel < 0:
		return
	var at := ceili(_pos[reel]) % SYMBOLS
	_pos[reel] = at
	_stopped[reel] = _strips[reel][at]
	if reel == 2:
		finish(_score())


func _step(delta: float) -> void:
	for i in 3:
		if _stopped[i] < 0:
			_pos[i] = fmod(_pos[i] + SPEED[i] * delta, SYMBOLS)


func _score() -> int:
	var a := _stopped[0]
	var b := _stopped[1]
	var c := _stopped[2]
	if a == b and b == c:
		return 3 if a == CROWN else 2
	return 1 if a == b or b == c or a == c else 0


func _scene(_who: int) -> Dictionary:
	return {strips = _strips.duplicate(true), pos = _pos.duplicate(), stopped = _stopped.duplicate(), crown = CROWN}
