extends GameSample

const Logic := preload("res://minihry/kosik/logic.gd")

var _g: Minigame


## Celá hra: první tři kola sedí oběma, v posledním se jeden splete a druhý odjede ve vozíku.
func moments() -> Array:
	_start(9)
	var out := []
	_play(1.4)
	out.append(_now(1.0))
	for step: float in [1.9, 1.3]:
		_play(step)
		out.append(_now(0.4))
	_to("vstup")
	_play(0.3)
	out.append(_now(0.5))
	_type(0, 2)
	_type(1, 1)
	_play(1.2)
	out.append(_now(0.4))
	_type(0, 4)
	_type(1, 4)
	_play(1.6)
	out.append(_now(0.7))
	for i in 2:
		_to("vstup")
		_play(1.0 + 0.4 * i)
		_type(0, 8)
		_play(0.5)
		_type(1, 8)
	_to("ukazka")
	_play(4.0)
	out.append(_now(0.4))
	_to("vstup")
	_play(2.5)
	_type(0, 5)
	_type(1, 6)
	_play(0.4)
	out.append(_now(0.4))
	_g.handle_input(1, {item = _wrong(6)})
	out.append(_now(0.4))
	_play(1.0)
	_type(0, 8)
	_play(1.8)
	out.append(_now(0.8))
	_to("konec")
	out.append(_now(0.5))
	out.append(_now(1.4))
	return out


func _start(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng})


func _play(seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		_g.tick(1.0 / 30.0)


func _to(phase: String) -> void:
	for i in 900:
		if _g.view_for(Minigame.PC).phase == phase:
			return
		_g.tick(1.0 / 30.0)


## Doťuká správně až do daného počtu věcí.
func _type(player: int, until: int) -> void:
	var v := _g.view_for(Minigame.PC)
	for i in range(v.right[player], mini(until, v.length)):
		_g.handle_input(player, {item = v.row[i]})


func _wrong(index: int) -> String:
	var item: String = _g.view_for(Minigame.PC).row[index]
	return Logic.ITEMS[(Logic.ITEMS.find(item) + 1) % Logic.ITEMS.size()]


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


## Řadu telefon nezná, robot tedy jen hádá.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "vstup" or view.state != "pise" or rng.randf() > 0.08:
		return {}
	return {item = Logic.ITEMS[rng.randi() % Logic.ITEMS.size()], ms = int(view.clock * 1000.0)}
