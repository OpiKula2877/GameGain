extends GameSample

const Logic := preload("res://minihry/pojistky/logic.gd")
const DT := 1.0 / 60.0

var _g: Minigame


func moments() -> Array:
	_new(4)
	_run(0.4)
	var out := [_now(0.6)]
	_run(3.0)
	out.append(_now(0.5))
	solve(_g)
	_run(0.5)
	out.append(_now(1.0))
	_run(3.0)
	out.append(_now(0.4))
	spoil(_g)
	_run(0.2)
	out.append(_now(0.25))
	_run(2.0)
	solve(_g)
	_run(3.0)
	# U tlačítek rozmačkat půlku, u ostatních to nic neudělá.
	solve(_g, 2)
	out.append(_now(0.6))
	solve(_g)
	_run(2.0)
	var won := _now(1.8)
	_new(4)
	_run(2.0)
	for i in 3:
		spoil(_g)
		_run(1.0)
	out.append(_now(1.8))
	_new(4)
	_run(63.0)
	out.append(_now(1.8))
	# Výhra až nakonec, návod po ní zůstane nad hlavou.
	out.append(won)
	return out


## Správný tah podle návodu. presses omezí počet zmáčknutých tlačítek.
static func solve(g: Minigame, presses := 4) -> void:
	var e: int = g.view_for(Minigame.PC).electrician
	var box: Dictionary = g.view_for(e).box
	var book: Dictionary = g.view_for(1 - e).book
	if box.kind == "draty" and presses == 4:
		g.handle_input(e, {cut = book.draty[box.sign]})
	elif box.kind == "jistice" and presses == 4:
		g.handle_input(e, {set = book.jistice[box.sign]})
	elif box.kind == "tlacitka":
		for b: String in _order(box, book).slice(0, presses):
			g.handle_input(e, {press = b})


static func spoil(g: Minigame) -> void:
	var e: int = g.view_for(Minigame.PC).electrician
	var box: Dictionary = g.view_for(e).box
	var book: Dictionary = g.view_for(1 - e).book
	match box.kind:
		"draty":
			var bad: Array = box.wires.filter(func(c: String) -> bool: return c != book.draty[box.sign])
			g.handle_input(e, {cut = bad[0]})
		"jistice":
			g.handle_input(e, {set = book.jistice[box.sign].map(func(x: bool) -> bool: return not x)})
		"tlacitka":
			g.handle_input(e, {press = _order(box, book)[3]})


static func _order(box: Dictionary, book: Dictionary) -> Array:
	var has := func(b: String) -> bool: return box.buttons.has(b)
	for row: Array in book.tlacitka:
		if row.filter(has).size() == 4:
			return row.filter(has)
	return []


func _new(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, data = {}})


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		_g.tick(DT)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


## Robot návod neslyší, takže občas něco zkusí naslepo.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if not view.has("box") or view.ready_in > 0.0 or view.over or rng.randf() > 0.02:
		return {}
	var box: Dictionary = view.box
	match box.kind:
		"draty":
			return {cut = box.wires[rng.randi() % 4]}
		"jistice":
			return {set = [rng.randf() < 0.5, rng.randf() < 0.5, rng.randf() < 0.5, rng.randf() < 0.5]}
	return {press = box.buttons[rng.randi() % 4]}
