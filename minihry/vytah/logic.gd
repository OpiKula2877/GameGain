extends Activity
## Výtah: drž a jede, pusť a dojede setrvačností. Cílem je patro přesně na úrovni podlahy.
##
## Vstup: {hold = bool}. Puštění je konečné.
## Pohled: height a target v patrech, speed, slide (dojezd při puštění teď), error v metrech po dojetí.

const TOP := 12.0
const FLOOR_METERS := 3.0
const MAX_SPEED := 1.7
const START_SECONDS := 1.2
const BRAKE_SECONDS := 0.5
## Nejvyšší chyba v metrech pro 3, 2 a 1 bod.
const LIMITS: Array[float] = [0.18, 0.4, 0.9]

var _height := 0.0
var _speed := 0.0
var _target := 6
var _started := false
var _braking := false


func info() -> Dictionary:
	return {id = "vytah", title = "Výtah", kind = "solo", maps = ["sidliste"], controls = ["podrzeni"],
			rules = "Drž a výtah jede. Pusť včas, ještě kousek dojede. Trefit máš označené patro."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_target = rng.randi_range(5, 10)


func _seconds() -> float:
	return 14.0


func _play(data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not hold is bool or _braking:
		return
	if hold:
		_started = true
	elif _started:
		_braking = true


func _step(delta: float) -> void:
	if not _started:
		return
	if _braking:
		_speed = maxf(0.0, _speed - MAX_SPEED / BRAKE_SECONDS * delta)
	else:
		_speed = minf(MAX_SPEED, _speed + MAX_SPEED / START_SECONDS * delta)
	_height = minf(TOP, _height + _speed * delta)
	if _height >= TOP or (_braking and _speed == 0.0):
		_braking = true
		_speed = 0.0
		finish(_score())


func _score() -> int:
	for i in LIMITS.size():
		if _error() <= LIMITS[i]:
			return 3 - i
	return 0


func _error() -> float:
	return absf(_height - _target) * FLOOR_METERS


func _scene(_who: int) -> Dictionary:
	var v := {height = _height, target = _target, speed = _speed,
			slide = _speed * _speed * BRAKE_SECONDS / (2.0 * MAX_SPEED)}
	if phase in ["vysledek", "konec"]:
		v.error = _error()
	return v
