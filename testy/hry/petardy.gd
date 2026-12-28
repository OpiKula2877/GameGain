extends GameSample
## Chvíle vznikají ze skutečné logiky, jen se jí do sklepa sáhne rukou.

const Logic := preload("res://minihry/petardy/logic.gd")
const Cellar := preload("res://minihry/petardy/cellar.gd")

var _g: Logic


func _new() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_g = Logic.new()
	_g.setup({rng = rng})


## Postaví hráče, uklidí pod nimi a nechá logiku chvíli běžet.
func _stand(player: int, cell: Vector2i, off := Vector2.ZERO) -> void:
	_g._cellar.set_at(cell, Cellar.FLOOR)
	_g._walkers[player].pos = Vector2(cell) + off


func _clear(cells: Array) -> void:
	for c: Vector2i in cells:
		if _g._cellar.at(c) == Cellar.CRATE:
			_g._cellar.set_at(c, Cellar.FLOOR)


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_g.tick(1.0 / 60.0)


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait, {charge = _g._charge(0)}, {charge = _g._charge(1)})


func moments() -> Array:
	var out := []
	_new()
	_run(1.4)
	out.append(_shot(1.2))
	_run(1.8)
	# Chodí se, první petarda leží a věci čekají na zemi.
	_clear([Vector2i(4, 8), Vector2i(5, 8), Vector2i(4, 7), Vector2i(4, 6), Vector2i(3, 6), Vector2i(2, 6), Vector2i(9, 2), Vector2i(8, 2), Vector2i(8, 1), Vector2i(8, 3)])
	_g._drops = {Vector2i(4, 6): "dosah", Vector2i(8, 2): "petarda", Vector2i(4, 8): "boty"}
	_stand(0, Vector2i(2, 6), Vector2(0.4, 0))
	_g.handle_input(0, {x = 1.0, y = 0.0})
	_stand(1, Vector2i(10, 2))
	_g.handle_input(1, {put = true})
	_g._walkers[1].pos = Vector2(10, 0)
	_run(0.25)
	out.append(_shot(0.6))
	# Řetěz petard těsně před ranou.
	_g.handle_input(0, {x = 0.0, y = 0.0})
	_g._drops.erase(Vector2i(4, 6))
	_g._kit[0] = {petarda = 3, dosah = 3, boty = 1}
	_clear([Vector2i(6, 6), Vector2i(5, 6), Vector2i(6, 7), Vector2i(6, 5), Vector2i(6, 4), Vector2i(5, 4), Vector2i(7, 4)])
	for c in [Vector2i(4, 6), Vector2i(6, 6), Vector2i(6, 4)]:
		_stand(0, c)
		_g.handle_input(0, {put = true})
	_stand(0, Vector2i(2, 8))
	_stand(1, Vector2i(8, 4))
	_run(1.25)
	out.append(_shot(0.5))
	_run(0.74)
	out.append(_shot(0.12))
	_run(0.12)
	out.append(_shot(0.35))
	# Strop padá, hráči se cpou doprostřed.
	_g._rounds._left = 23.0
	_g._bombs.clear()
	_g._fire.clear()
	_clear([Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(9, 4), Vector2i(10, 4)])
	_stand(0, Vector2i(3, 4))
	_stand(1, Vector2i(9, 4))
	_g._safe = [0.0, 0.0] as Array[float]
	_g._stun = [0.0, 0.0] as Array[float]
	_run(0.4)
	out.append(_shot(0.7))
	_g._stun = [0.0, 0.0] as Array[float]
	_g._safe = [0.0, 0.0] as Array[float]
	_g._rounds.scores = [2, 1]
	_g._hits = [1, 2]
	_stand(1, Vector2i(6, 4))
	_g.handle_input(1, {put = true})
	_run(2.05)
	out.append(_shot(0.4))
	_run(3.0)
	out.append(_shot(1.8))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and rng.randf() < 0.06:
		return {put = true}
	if rng.randf() < 0.7:
		return {}
	var way := Vector2.from_angle(rng.randi_range(0, 3) * PI / 2.0)
	return {x = way.x, y = way.y, live = true}
