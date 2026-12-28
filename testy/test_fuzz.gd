extends TestCase
## Každá minihra musí přežít nesmyslné vstupy, pauzy i výpadky a včas skončit.

const RUNS := 60
## Klíče vstupů, které hry znají. Doplní se samy z toho, co posílá vzorek hry.
const KEYS := ["round", "cue", "ms", "side", "mine", "cell", "stop", "choice", "points", "start", "clear",
		"x", "y", "live", "pick"]

var _rng := RandomNumberGenerator.new()
var _keys: Array = KEYS.duplicate()


func _value() -> Variant:
	match _rng.randi() % 14:
		0: return null
		1: return -1
		2: return 1 << 60
		3: return NAN
		4: return INF
		5: return "L"
		6: return "P"
		7: return "x".repeat(500)
		8: return true
		9: return {a = 1}
		10: return [[0.5, 0.5], [2, -3], ["a", null], 5]
		11: return []
		12: return _rng.randf()
	return _rng.randi() % 16


func _data() -> Dictionary:
	var d := {}
	for i in _rng.randi() % 4:
		d[_keys[_rng.randi() % _keys.size()]] = _value()
	return d


func _run(id: String, seed: int) -> void:
	_rng.seed = seed
	var s := GameState.create({}, seed)
	for i in 2:
		s.players[i].pawn = ["bob", "kapr"][i]
	s.round = 1
	var f := GameFlow.new(s, MinigameRegistry.create, MinigameRegistry.ids())
	f.stake = "vsechno"
	if MinigameRegistry.create(id).info().kind == "solo":
		f._activities = [id]
		f._land_on_activity()
	else:
		f._open_minigame(id)
	for p in 2:
		f.act(p, {a = "pripraven", step = f.step})
	var sample := GameSample.of(id)
	var time := 0.0
	while f.phase == "minihra" and time < 300.0:
		for i in _rng.randi() % 4:
			var p := _rng.randi() % 2
			# Napůl nesmysly, napůl uvěřitelná hra.
			var data := _data() if _rng.randf() < 0.5 else sample.input(_rng, f.minigame.view_for(p))
			for key: Variant in data:
				if not _keys.has(key):
					_keys.append(key)
			f.act(p, {a = "vstup", data = data, step = f.step})
			if f.phase != "minihra":
				break
		if _rng.randf() < 0.03:
			f.set_connected(0, false)
			f.tick(5.0)
			f.view_for(1)
			f.set_connected(0, true)
		for who in [0, 1]:
			f.view_for(who)
		if f.phase == "minihra":
			f.minigame.view_for(Minigame.PC)
		var delta := _rng.randf_range(0.05, 0.6)
		time += delta
		f.tick(delta)
	ok(f.phase != "minihra", "%s neskončila, seed %d" % [id, seed])


func _runs(id: String) -> void:
	for i in RUNS:
		_run(id, i)
		if failures.size() > 3:
			return


func test_all_games() -> void:
	for id in games():
		_runs(id)
