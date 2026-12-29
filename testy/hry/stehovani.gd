extends GameSample

const Logic := preload("res://minihry/stehovani/logic.gd")
const DT := 1.0 / 60.0
const SEED := 3

var _g: Minigame
var _pair: StehovaniPair


## Skutečné stěhování dvou robotů, zastavené v zajímavých chvílích.
func moments() -> Array:
	_new(SEED, 0.9)
	_play(1.2)
	var out := [_now(0.6)]
	_until(func() -> bool: return _g.phase == "nesou")
	_play(2.6)
	out.append(_now(0.4))
	_until(func() -> bool: return _g.couch.pos.x > 4.6)
	out.append(_now(0.4))
	_until(func() -> bool: return StehovaniStairs.row_of(_g.couch.pos) == 1 and _g.couch.pos.x < 1.0)
	out.append(_now(0.4))
	_until(func() -> bool: return _g.people.doors.any(func(d: Dictionary) -> bool: return d.out >= 1.0))
	out.append(_now(0.4))
	_until(func() -> bool: return StehovaniStairs.row_of(_g.couch.pos) == 2 and _g.couch.pos.x > -1.5)
	out.append(_now(0.4))
	_new(SEED, 0.2)
	_until(func() -> bool: return _g.hits > 0)
	out.append(_now(0.2))
	_until(func() -> bool: return _g.hits == Logic.MOST or _g.phase == "konec")
	out.append(_now(0.2))
	out.append_array([_end("rozbity", 7.0), _end("pozde", 14.0), _end("doma", 90.0)])
	return out


## Konec po tolika vteřinách nošení. Scéna schodiště postaví jen jednou, proto mají všechny chvíle stejné semínko.
func _end(why: String, seconds: float) -> Dictionary:
	_new(SEED, 0.9)
	_until(func() -> bool: return _g.phase == "nesou")
	for i in roundi(seconds / DT):
		if _g.phase == "nesou":
			_step()
	if why != "doma":
		_g.hits = 5 if why == "rozbity" else 2
		_g._crash({at = _g.couch.pos, what = null})
		_g._finish(why)
	return _now(1.6)


func _new(seed: int, skill: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, data = {}})
	_pair = StehovaniPair.new(skill, seed)


func _play(seconds: float) -> void:
	for i in roundi(seconds / DT):
		_step()


func _until(done: Callable) -> void:
	for i in 60 * 70:
		if done.call():
			return
		_step()


func _step() -> void:
	_pair.play(_g, DT)
	_g.tick(DT)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


## Robot tlačí většinou nahoru po schodech, občas kamkoli.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "nesou" or rng.randf() > 0.4:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf()
	return {x = way.x, y = way.y, live = true}
