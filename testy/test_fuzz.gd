extends TestCase
## Každá minihra musí přežít nesmyslné vstupy, pauzy i výpadky a včas skončit.

const RUNS := 200
const KEYS := ["round", "cue", "ms", "side", "mine", "cell", "stop", "choice", "word", "guess",
		"points", "start", "clear"]

var _rng := RandomNumberGenerator.new()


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
		d[KEYS[_rng.randi() % KEYS.size()]] = _value()
	return d


func _run(id: String, seed: int) -> void:
	_rng.seed = seed
	var s := GameState.create({}, seed)
	for i in 2:
		s.players[i].pawn = ["bob", "kapr"][i]
	s.round = 1
	var f := GameFlow.new(s, MinigameRegistry.create, MinigameRegistry.ids())
	f.stake = "vsechno"
	f._open_minigame(id)
	for p in 2:
		f.act(p, {a = "pripraven", step = f.step})
	var time := 0.0
	while f.phase == "minihra" and time < 300.0:
		for i in _rng.randi() % 4:
			f.act(_rng.randi() % 2, {a = "vstup", data = _data(), step = f.step})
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


func test_serif() -> void:
	_runs("serif")


func test_pretahovana() -> void:
	_runs("pretahovana")


func test_minove_pole() -> void:
	_runs("minove_pole")


func test_telepatie() -> void:
	_runs("telepatie")


func test_malir() -> void:
	_runs("malir")
