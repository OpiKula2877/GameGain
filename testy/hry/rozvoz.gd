extends GameSample
## Chvíle vznikají z opravdové jízdy simulované dvojice, některé se jen přistrčí.

const Logic := preload("res://minihry/rozvoz/logic.gd")

var _g: Logic
var _pair: RozvozPair


func moments() -> Array:
	var out := []
	_new(6)
	_play(1.3)
	out.append(_now(1.2))
	_until(func(v: Dictionary) -> bool: return v.phase == "jizda" and v.along > 9.0)
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.walkers.any(func(w: Dictionary) -> bool: return w.s - v.along < 9.0 and w.s > v.along + 6.0))
	out.append(_now(0.5))
	_g.handle_input(_g.driver, {horn = true})
	_play(0.2)
	out.append(_now(0.3))
	_until(func(v: Dictionary) -> bool: return absf(v.route.bend(v.along)) > 0.09)
	_play(0.5)
	_g.scooter.slip = 0.7
	out.append(_now(0.6))
	_play(0.06)
	_g._cause = "klouzla"
	_g.lose_slice()
	out.append(_now(0.35))
	_until(func(v: Dictionary) -> bool: return v.along > v.route.half - 9.0)
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.phase == "stridani")
	out.append(_now(0.45))
	_play(1.6)
	out.append(_now(1.4))
	_until(func(v: Dictionary) -> bool: return v.cars.any(func(c: Dictionary) -> bool: return c.s - v.along < 8.0 and c.s > v.along + 6.0))
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.along > v.route.length - 8.0)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.phase == "konec")
	out.append(_now(0.7))
	_play(1.5)
	out.append(_now(1.4))
	_new(6)
	_until(func(v: Dictionary) -> bool: return v.along > 30.0)
	_g.slices = 1
	_g._cause = "zed"
	_g.lose_slice()
	_play(1.5)
	out.append(_now(2.0))
	return out


func _new(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, data = {}})
	_pair = RozvozPair.new(0, 0.8, seed)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func _until(reached: Callable) -> void:
	for i in 4000:
		if reached.call(_g.view_for(Minigame.PC)):
			return
		_play(0.03)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.034):
		for p in 2:
			var data := _pair.play(p, _g.view_for(Minigame.PC), _g.route, 1.0 / 30.0)
			if not data.is_empty():
				_g.handle_input(p, data)
		_g.tick(1.0 / 30.0)


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "konec" or rng.randf() < 0.75:
		return {}
	if not view.driving:
		return {gas = rng.randf() < 0.75, brake = rng.randf() < 0.12}
	return {horn = true} if rng.randf() < 0.1 else {x = rng.randf_range(-1.0, 1.0), live = true}
