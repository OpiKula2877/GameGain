extends GameSample

const Logic := preload("res://minihry/cesta_domu/logic.gd")

var _game: Minigame


## Opravdová hra: stejná cesta, půlka cesty, výhra. Druhá: jeden usne venku a pak každý jinudy.
func moments() -> Array:
	_new(5)
	var out := [_now(1.2)]
	_draw(0, [CestaYard.PUB, _stop(0, 0)])
	_draw(1, [CestaYard.PUB, _stop(1, 0), _stop(1, 2) + Vector2(0.2, 0.9)])
	out.append(_now(0.8))
	_walk(0, 0, 2)
	out.append(_now(0.8))
	_draw(1, [_stop(1, 2) + Vector2(0.2, 0.9), _stop(1, 2), CestaYard.DOOR])
	for step: Array in [[0.3, 0.2], [1.6, 0.4], [2.0, 0.9]]:
		_game.tick(step[0])
		out.append(_now(step[1]))
	_game.tick(2.2)
	_walk(0, 1, 2)
	_walk(1, 1, 3)
	for step: Array in [[2.4, 0.5], [2.2, 1.1]]:
		_game.tick(step[0])
		out.append(_now(step[1]))
	_game.tick(1.5)
	out.append(_now(0.8))
	_walk(0, 0, 3)
	_walk(1, 0, 3)
	_game.tick(2.0)
	out.append(_now(0.5))
	_game.tick(2.6)
	out.append(_now(0.8))
	_game.tick(1.5)
	out.append(_now(1.4))
	_new(9)
	_walk(0, 0, 3)
	_draw(1, [CestaYard.PUB, _stop(1, 1), Vector2(signf(_stop(1, 1).x) * 1.6, 0.4)])
	_game.tick(Logic.SECONDS)
	_game.tick(4.6)
	out.append(_now(1.1))
	_game.tick(1.5)
	_walk(0, 0, 2)
	_walk(1, 1, 3)
	_game.tick(4.6)
	out.append(_now(1.1))
	_game.tick(1.5)
	out.append(_now(1.2))
	return out


func _new(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_game = Logic.new()
	_game.setup({rng = rng})


func _stop(player: int, index: int) -> Vector2:
	return _game.view_for(player).stops[index].at


func _walk(player: int, a: int, b: int) -> void:
	_draw(player, [CestaYard.PUB, _stop(player, a), _stop(player, b), CestaYard.DOOR])


## Čára s malým obloučkem mezi místy, jako od ruky.
func _draw(player: int, places: Array) -> void:
	for i in places.size():
		var from: Vector2 = places[maxi(i - 1, 0)]
		var hand := PackedVector2Array()
		for k in range(1, 9):
			var bow: Vector2 = (places[i] - from).orthogonal() * 0.05 * sin(k / 8.0 * PI) * (1 if i % 2 else -1)
			hand.append(paper(from.lerp(places[i], k / 8.0) + bow))
		_game.handle_input(player, {draw = hand, start = i == 0})
		_game.tick(0.04)


static func paper(at: Vector2) -> Vector2:
	return at / CestaYard.HALF / 2.0 + Vector2.ONE / 2.0


func _now(wait: float) -> Dictionary:
	return {pc = _game.view_for(Minigame.PC), phones = [_game.view_for(0), _game.view_for(1)], wait = wait}


## Bot kreslí po kouscích od konce své čáry k první zastávce v každé půlce a domů.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "kresli" or view.answered[view.get("me", 0)] or rng.randf() > 0.25:
		return {}
	if view.route.is_empty():
		return {draw = PackedVector2Array([paper(CestaYard.PUB)]), start = true}
	var stops := PackedVector2Array(view.stops.map(func(s: Dictionary) -> Vector2: return s.at))
	var route := CestaRoute.new(stops, PackedVector2Array())
	route.adopt(view.route, false)
	var goal: Vector2 = CestaYard.DOOR if route.ready() else stops[route.missing() * 2]
	var end: Vector2 = view.route[-1]
	var step := end + (goal - end).limit_length(1.4)
	return {draw = PackedVector2Array([paper(end), paper(step)]), start = true}
