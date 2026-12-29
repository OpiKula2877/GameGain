extends Activity
## Polena: ukazatel kmitá, klepnutí sekne. Tři polena, každé rychlejší a s užším středem.
##
## Vstup: {tap = true}.
## Pohled: at (-1 až 1), zone (polovina šířky středu), log (0 až 2), ready, last {at, hit}.

const LOGS := 3
const SPEED: Array[float] = [1.9, 2.5, 3.2]
const ZONE: Array[float] = [0.24, 0.2, 0.17]
const PAUSE := 1.0

var _log := 0
var _time := 0.0
var _pause := 0.0
var _last := {}


func info() -> Dictionary:
	return {id = "polena", title = "Polena", kind = "solo", maps = ["kopec"], controls = ["klepani"],
			rules = "Klepni, když je sekera přesně nad středem polena. Každé další je těžší."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_time = rng.randf() * 4.0


func _seconds() -> float:
	return 13.0


func _play(data: Dictionary) -> void:
	var tap: Variant = data.get("tap")
	if not (tap is bool and tap) or _pause > 0.0:
		return
	var hit := absf(_at()) <= ZONE[_log]
	_last = {at = _at(), hit = hit}
	if hit:
		points += 1
	_pause = PAUSE


func _step(delta: float) -> void:
	if _pause <= 0.0:
		_time += delta * SPEED[_log]
		return
	_pause -= delta
	if _pause <= 0.0:
		_log += 1
		if _log >= LOGS:
			_log = LOGS - 1
			finish(points)


## Kmitání tam a zpět stálou rychlostí.
func _at() -> float:
	return pingpong(_time, 2.0) - 1.0


func _scene(_who: int) -> Dictionary:
	return {at = _at(), zone = ZONE[_log], log = _log, ready = _pause <= 0.0, last = _last.duplicate()}
