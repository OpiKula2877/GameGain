extends TestCase

const Logic := preload("res://minihry/garaze/logic.gd")

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _open() -> Array:
	return _pc().garages.filter(func(x: Dictionary) -> bool: return not x.closed).map(func(x: Dictionary) -> String: return x.id)


func _pick(a: String, b: String) -> void:
	g.handle_input(0, {pick = [a]})
	g.handle_input(1, {pick = [b]})
	eq(_pc().phase, "odhaleni")


func test_two_matches_are_enough() -> void:
	_new()
	for i in 2:
		var id: String = _open()[0]
		_pick(id, id)
		eq(_pc().points, i + 1)
		eq(g.result(), {})
		g.tick(Logic.SHOW_SECONDS + 0.1)
	eq(g.result(), {success = true})


func test_three_misses_are_the_end() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_pick(_open()[0], _open()[1])
		g.tick(Logic.SHOW_SECONDS + 0.1)
	eq(g.result(), {success = false})


func test_opened_garages_close_for_good() -> void:
	_new()
	var first := _open()
	eq(first.size(), 8)
	_pick(first[2], first[5])
	eq(_open().size(), 8, "při odhalení jsou ještě na očích")
	g.tick(Logic.SHOW_SECONDS + 0.1)
	eq(_open(), first.filter(func(id: String) -> bool: return id != first[2] and id != first[5]))
	eq(g.view_for(0).order.size(), 6)
	g.handle_input(0, {pick = [first[2]]})
	eq(_pc().answered, [false, false], "zavřená garáž se vybrat nedá")
	_pick(_open()[0], _open()[0])
	g.tick(Logic.SHOW_SECONDS + 0.1)
	eq(_open().size(), 5)


func test_ends_without_a_touch() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		g.tick(0.1)
		time += 0.1
	eq(g.result(), {success = false})
	ok(time <= 60.0, "trvalo %.0f s" % time)


func test_choice_is_secret() -> void:
	_new()
	var id: String = _open()[3]
	var before := var_to_str(g.view_for(0))
	g.handle_input(1, {pick = [id]})
	var v := g.view_for(0)
	eq(v.answered, [false, true])
	v.answered = [false, false]
	eq(var_to_str(v), before, "kromě toho, že soupeř zvolil, se nic nezmění")
	ok(not _pc().has("choices"), "PC vidí oba hráči")


func test_no_agreement_on_places_works() -> void:
	for seed in 50:
		_new(seed)
		var a: Array = g.view_for(0).order
		var b: Array = g.view_for(1).order
		for i in a.size():
			ok(a[i] != b[i])


func test_garages_change_from_game_to_game() -> void:
	var sets := {}
	for seed in 20:
		_new(seed)
		eq(_pc().garages.size(), 8)
		var ids := _open()
		ids.sort()
		sets[str(ids)] = true
	ok(sets.size() > 12, "sad obrázků %d" % sets.size())


func test_every_picture_is_small_and_reaches_the_phone() -> void:
	for id: String in Logic.PICTURES:
		var path := "res://ui/obrazky/vec_%s.webp" % id
		ok(ResourceLoader.exists(path), path)
		if FileAccess.file_exists(path):
			ok(FileAccess.get_file_as_bytes(path).size() <= 15 * 1024, "%s je moc velký" % path)


## Dvojice, která se trochu zná: každý z nich s danou šancí zvolí nejnápadnější obrázek, jinak cokoli.
func _success_rate(taste: float) -> float:
	var won := 0
	for seed in 600:
		_new(seed)
		while g.result().is_empty():
			var open := _open()
			var ids: Array = [0, 1].map(func(_p: int) -> String: return open[0] if rng.randf() < taste else open[rng.randi() % open.size()])
			_pick(ids[0], ids[1])
			g.tick(Logic.SHOW_SECONDS + 0.1)
		won += int(g.result().success)
	return won / 600.0


func test_decent_pair_succeeds_about_every_other_time() -> void:
	var blind := _success_rate(0.0)
	var decent := _success_rate(0.55)
	print("     garáže: naslepo %.0f %%, slušná dvojice %.0f %%" % [blind * 100, decent * 100])
	ok(blind < 0.3)
	ok(decent > 0.5 and decent < 0.7)
