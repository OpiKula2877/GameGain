extends Activity
## Med: ruka v úlu. Čím déle, tím víc medu, ale žihadlo vezme všechno. Úl občas zabzučí
## planě, před žihadlem zabzučí vždycky.
##
## Vstup: {hold = bool}. Vytažení ruky je konečné.
## Pohled: time (jak dlouho je ruka v úlu), honey (body, které by teď byly), buzz, stung.

const NEED: Array[float] = [2.2, 4.2, 6.2]
const STING_MIN := 3.0
const STING_MAX := 9.5
const BUZZ_SECONDS := 0.7

var _time := 0.0
var _holding := false
var _stung := false
var _sting := 6.0
var _buzzes: Array[float] = []


func info() -> Dictionary:
	return {id = "med", title = "Med", kind = "solo", maps = ["kopec"], controls = ["podrzeni"],
			rules = "Drž ruku v úlu a pusť dřív, než dostaneš žihadlo. Čím déle, tím víc medu."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_sting = rng.randf_range(STING_MIN, STING_MAX)
	for i in rng.randi_range(1, 2):
		_buzzes.append(rng.randf_range(1.0, STING_MAX - 1.0))
	_buzzes.append(_sting - BUZZ_SECONDS)


func _seconds() -> float:
	return 14.0


func _play(data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not hold is bool:
		return
	if hold:
		_holding = true
	elif _holding:
		finish(_honey())


func _step(delta: float) -> void:
	if not _holding:
		return
	_time += delta
	if _time >= _sting:
		_stung = true
		finish(0)


## Kdo sáhne do úlu pozdě, dostane při vypršení času aspoň to, co už má.
func _points_at_end() -> int:
	return _honey()


func _honey() -> int:
	return 0 if _stung else NEED.filter(func(n): return _time >= n).size()


func _scene(_who: int) -> Dictionary:
	return {time = _time, honey = _honey(), stung = _stung,
			buzz = _holding and _buzzes.any(func(b): return b <= _time and _time < b + BUZZ_SECONDS)}
