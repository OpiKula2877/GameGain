class_name BabkaOknoBot
extends MinigameBot
## Robot na Babku v okně i se svým telefonem a sítí. skill 0 až 1 je postřeh a to, jak brzy zase vyrazí.
## Zprávy mají zpoždění delay (s) jedním směrem a časy v nich měří telefon stejně jako ve skutečné hře.

const BEAT := 0.1

var delay := 0.04

var _now := 0.0
var _press := false
var _decide := INF
var _goal := false
var _phase := ""
var _beat := 0.0
var _mail: Array[Dictionary] = []


func _init(player := 0, skill := 0.6, seed := 0, lag := 0.04) -> void:
	super(player, skill, seed * 31 + 5 + player)
	delay = lag


## Zprávy, které v tuhle chvíli dorazily na PC.
func play(v: Dictionary, delta: float) -> Array[Dictionary]:
	_now += delta
	_think(v)
	if _now >= _decide:
		_decide = INF
		if _goal != _press:
			_press = _goal
			_beat = BEAT
			_post(v, {hold = _press})
	if _press:
		_beat -= delta
		if _beat <= 0.0:
			_beat = BEAT
			_post(v, {hold = true, beat = true})
	var out: Array[Dictionary] = []
	while not _mail.is_empty() and _mail[0].at <= _now:
		out.append(_mail.pop_front().data)
	return out


func _think(v: Dictionary) -> void:
	var phase: String = v.phase
	if v.caught[me] > 0.0:
		phase = "chycen"
	if phase == _phase:
		return
	_phase = phase
	var slow := lerpf(0.42, 0.24, _skill) * _rng.randf_range(0.8, 1.3)
	match phase:
		"klid":
			_plan(true, slow + _rng.randf() * 0.5 * (1.0 - _skill))
		"varovani":
			# Kdo si věří, ještě chvilku jede.
			_plan(false, slow + (_rng.randf() * 0.35 if _rng.randf() < 0.45 else 0.0))
		"kouka", "chycen":
			if _press and _decide == INF:
				_plan(false, slow)


func _plan(press: bool, after: float) -> void:
	_goal = press
	_decide = _now + after


## Telefon zná čas hry z pohledů, které k němu taky chvíli letěly.
func _post(v: Dictionary, data: Dictionary) -> void:
	data.t = v.time - delay
	_mail.append({at = _now + delay, data = data})


## Pro hru jednoho: na babku kouká na PC.
func act(_phone: Dictionary, pc: Dictionary) -> Array:
	return play(pc, pace())


func pace() -> float:
	return 1.0 / 30.0
