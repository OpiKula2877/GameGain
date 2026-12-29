extends Activity
## Koš: tři hody švihem. Síla musí sedět na vzdálenost, směr na vítr.
##
## Vstup: {power = 0 až 1, side = -1 až 1}.
## Pohled: need (potřebná síla), wind, ready, shots, last {power, side, hit}, flight (0 až 1).

const SHOTS := 3
const POWER_ERROR := 0.09
const SIDE_ERROR := 0.16
const FLIGHT_SECONDS := 1.1

var _need := 0.6
var _wind := 0.0
var _shots := 0
var _last := {}
var _flight := 1.0


func info() -> Dictionary:
	return {id = "kos", title = "Koš", kind = "solo", maps = ["sidliste"], controls = ["svih"],
			rules = "Švihem hoď na koš. Vzdálenost i vítr se mění. Za každý koš je bod."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_aim()


func _seconds() -> float:
	return 15.0


func _play(data: Dictionary) -> void:
	if _flight < 1.0 or _shots >= SHOTS or not data.has("power") or not data.has("side"):
		return
	var power := clampf(number(data, "power", 0.0), 0.0, 1.0)
	var side := clampf(number(data, "side", 1.0), -1.0, 1.0)
	_last = {power = power, side = side,
			hit = absf(power - _need) <= POWER_ERROR and absf(side + _wind) <= SIDE_ERROR}
	_shots += 1
	_flight = 0.0


func _step(delta: float) -> void:
	if _flight >= 1.0:
		return
	_flight = minf(1.0, _flight + delta / FLIGHT_SECONDS)
	if _flight < 1.0:
		return
	if _last.hit:
		points += 1
	if _shots >= SHOTS:
		finish(points)
	else:
		_aim()


func _aim() -> void:
	_need = rng.randf_range(0.4, 0.85)
	_wind = rng.randf_range(-0.5, 0.5)


func _scene(_who: int) -> Dictionary:
	return {need = _need, wind = _wind, ready = _flight >= 1.0 and _shots < SHOTS, shots = _shots,
			last = _last.duplicate(), flight = _flight}
