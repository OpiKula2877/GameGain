extends Activity
## Medovina: drž a nalévej do rohu. Po puštění ještě doroste pěna. Přelitý roh nemá nic.
##
## Vstup: {hold = bool}. Puštění je konečné.
## Pohled: level (0 až 1), foam (o kolik ještě doroste), target, pouring, spilled.

const FILL_SPEED := 0.2
const FOAM := 0.07
const FOAM_SECONDS := 0.9
## Nejvyšší odchylka od rysky pro 3, 2 a 1 bod.
const LIMITS: Array[float] = [0.025, 0.055, 0.11]

var _level := 0.0
var _target := 0.7
var _foam_left := FOAM
var _pouring := false
var _done := false


func info() -> Dictionary:
	return {id = "medovina", title = "Medovina", kind = "solo", maps = ["valhala"], controls = ["podrzeni"],
			rules = "Drž a nalévej po rysku. Pěna po puštění ještě doroste. Nepřelij!"}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_target = rng.randf_range(0.55, 0.9)


func _seconds() -> float:
	return 13.0


func _play(data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not hold is bool or _done:
		return
	if hold:
		_pouring = true
	elif _pouring:
		_pouring = false
		_done = true


func _step(delta: float) -> void:
	if _pouring:
		_level += FILL_SPEED * delta
	elif _done:
		var grow := minf(_foam_left, FOAM / FOAM_SECONDS * delta)
		_foam_left -= grow
		_level += grow
		if _foam_left <= 0.0:
			finish(_score())
	if _level >= 1.0:
		_pouring = false
		_done = true
		finish(0)


func _score() -> int:
	for i in LIMITS.size():
		if absf(_level - _target) <= LIMITS[i]:
			return 3 - i
	return 0


func _scene(_who: int) -> Dictionary:
	return {level = minf(1.0, _level), foam = _foam_left, target = _target, pouring = _pouring,
			spilled = _level >= 1.0}
