extends GameSample
## Chvíle vznikají ze skutečné logiky, jen se lodě a krávy přistrčí na místo.

const Logic := preload("res://minihry/ufo/logic.gd")

var _g: Logic


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_g.tick(1.0 / 60.0)


func _hover(player: int, at: Vector2, vel := Vector2.ZERO) -> void:
	_g._ships[player].pos = at
	_g._ships[player].vel = vel


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait)


func moments() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	_g = Logic.new()
	_g.setup({rng = rng})
	_run(1.4)
	out.append(_shot(1.0))
	_run(2.6)
	# Jeden zvedá, druhý veze domů.
	_g._herd.add(Vector2(-2.4, 1.2), false)
	_hover(0, Vector2(-2.3, 1.2))
	_g.handle_input(0, {beam = true})
	_g._cargo[1] = {fat = true}
	_hover(1, Vector2(1.6, -1.2), Vector2(2.4, 0.4))
	_g.handle_input(1, {x = 1.0, y = 0.2})
	_run(0.6)
	out.append(_shot(0.9))
	# Náklad je nahoře a soupeř se řítí.
	_run(0.7)
	_g._rounds.scores = [3, 4]
	_hover(0, Vector2(-1.2, 0.4))
	_g._cargo[0] = {fat = false}
	_hover(1, Vector2(1.4, 0.4), Vector2(-7, 0))
	_g.handle_input(1, {x = -1.0, y = 0.0})
	out.append(_shot(0.5))
	_run(0.25)
	out.append(_shot(0.3))
	# Sedlák se napřahuje a píchá.
	_g._farmer.pos = Vector2(1.9, 1.9)
	_g._farmer.rest = 0.0
	_g._stun = [0.0, 0.0] as Array[float]
	_g._cargo[1] = {fat = true}
	_hover(1, Vector2(2.3, 1.2))
	_hover(0, Vector2(-3.0, -2.0))
	_g.handle_input(0, {beam = false, x = 0.0, y = 0.0})
	_g.handle_input(1, {x = 0.0, y = 0.0})
	_run(0.45)
	out.append(_shot(0.7))
	_run(0.22)
	out.append(_shot(0.35))
	_g._rounds.scores = [9, 6]
	_run(0.6)
	_g._rounds.finish()
	_run(0.1)
	out.append(_shot(0.7))
	_run(3.5)
	out.append(_shot(1.4))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and rng.randf() < 0.05:
		return {beam = rng.randf() < 0.8}
	if rng.randf() < 0.9:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU)
	return {x = way.x, y = way.y, live = true}
