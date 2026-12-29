extends GameSample

const Logic := preload("res://minihry/zachod/logic.gd")

var _g: Minigame
var _pair: ZachodPair


## Skutečná cesta simulované dvojice, zastavená v zajímavých chvílích, a všechny tři konce.
func moments() -> Array:
	_new(11, 0.9)
	_play(1.0)
	var out := [_now(1.0)]
	_play(6.0)
	out.append(_now(0.6))
	_until(func() -> bool: return not _g.cat.gone and _g.cat.pos.distance_to(_g.pos) < 1.5)
	out.append(_now(0.5))
	_new(3, 0.3)
	_until(func() -> bool: return _g.bumps == 1)
	out.append(_now(0.25))
	_until(func() -> bool: return _g.bumps == 2 or _g.phase == "konec")
	out.append(_now(0.5))
	for seed in range(20, 60):
		_new(seed, 1.0)
		_until(func() -> bool: return _g.phase == "konec")
		if _g._why == "zachod":
			break
	out.append(_now(2.0))
	_new(3, 0.2)
	_until(func() -> bool: return _g.phase == "konec")
	out.append(_now(1.4))
	_new(8, 0.9)
	_play(12.0)
	_g._left = 0.01
	_play(0.1)
	out.append(_now(2.0))
	return out


func _new(seed: int, skill: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, data = {last_walker = 1}})
	_pair = ZachodPair.new(skill, seed)


func _play(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_step()


func _until(done: Callable) -> void:
	for i in 60 * 70:
		if done.call():
			return
		_step()


func _step() -> void:
	var data := _pair.play(_g, 1.0 / 60.0)
	if not data.is_empty():
		_g.handle_input(_g.walker, data)
	_g.tick(1.0 / 60.0)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0).duplicate(true), _g.view_for(1).duplicate(true)], wait = wait}


## Telefon chodce sám cestu nezná, takže robot po síti jen bloudí.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if not view.walking or rng.randf() < 0.95:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf()
	return {x = way.x, y = way.y, live = true}
