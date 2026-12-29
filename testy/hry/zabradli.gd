extends GameSample

const Bot := preload("res://minihry/zabradli/bot.gd")
const Logic := preload("res://minihry/zabradli/logic.gd")

var _g: Minigame
var _bots: Array[MinigameBot] = []


## Skutečný zápas dvou robotů, zastavený v zajímavých chvílích.
func moments() -> Array:
	_new(3, [0.9, 0.55])
	_play(1.2)
	var out := [_now(0.8)]
	_play(6.0)
	out.append(_now(0.6))
	_until(func(v: Dictionary) -> bool: return v.time > 18.0 and absf(v.angle[0]) > 0.45)
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.fallen[1] >= 0.0)
	out.append(_now(0.45))
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_now(2.4))
	# Totéž s výhrou druhého, který ale nakonec spadl taky.
	_g._angle = [1.0, -1.0] as Array[float]
	_g._fallen = [31.0, 31.8] as Array[float]
	out.append(_now(2.4))
	_g._fallen = [31.0, 31.0] as Array[float]
	out.append(_now(1.6))
	return out


func _new(seed: int, skills: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [Bot.new(0, skills[0], seed), Bot.new(1, skills[1], seed + 9)]


func _play(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_step()


func _until(done: Callable) -> void:
	for i in 60 * 60:
		if done.call(_g.view_for(Minigame.PC)):
			return
		_step()


func _step() -> void:
	var v := _g.view_for(Minigame.PC)
	for p in 2:
		_g.handle_input(p, _bots[p].play(v, 1.0 / 60.0))
	_g.tick(1.0 / 60.0)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


## Robot ve hře po síti vyrovnává podle telefonu a občas mu ujede ruka.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if rng.randf() < 0.04:
		return {tilt = rng.randf_range(-0.6, 0.6), live = true}
	return {tilt = clampf(-(view.angle[view.me] * 2.2 + view.swing[view.me] * 1.1), -1.0, 1.0), live = true}
