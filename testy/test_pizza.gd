extends TestCase

const Logic := preload("res://minihry/pizza/logic.gd")

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _offer() -> Array:
	return _pc().offer


## Vybere přísady podle pořadí v nabídce.
func _pick(a: Array, b: Array) -> void:
	var offer := _offer()
	g.handle_input(0, {pick = a.map(func(i: int) -> String: return offer[i])})
	g.handle_input(1, {pick = b.map(func(i: int) -> String: return offer[i])})
	eq(_pc().phase, "odhaleni")


func _next() -> void:
	g.tick(Logic.SHOW_SECONDS + 0.1)


func test_shared_toppings_are_counted_in_any_order() -> void:
	_new()
	_pick([0, 1, 2], [2, 0, 5])
	eq(_pc().gain, 2)
	eq(_pc().points, 2)
	_next()
	_pick([3, 4, 5], [5, 4, 3])
	eq(_pc().gain, 3)
	_next()
	eq(g.result(), {success = true}, "pět společných stačí a třetí pizza se už nepeče")


func test_too_few_shared_toppings_fail() -> void:
	_new()
	_pick([0, 1, 2], [2, 3, 4])
	_next()
	eq(g.result(), {})
	_pick([0, 1, 2], [2, 3, 4])
	_next()
	eq(g.result(), {}, "třemi najednou se to ještě dá dohnat")
	_pick([0, 1, 2], [2, 1, 4])
	_next()
	eq(g.result(), {success = false})


func test_hopeless_pair_ends_early() -> void:
	_new()
	_pick([0, 1, 2], [3, 4, 5])
	_next()
	_pick([0, 1, 2], [2, 4, 5])
	_next()
	eq(g.result(), {success = false})


func test_every_pizza_has_other_toppings() -> void:
	for seed in 30:
		_new(seed)
		var seen := []
		for i in 3:
			var offer := _offer()
			eq(offer.size(), 8)
			var strange := offer.filter(func(id: String) -> bool: return Logic.STRANGE.has(id)).size()
			eq(strange, 3, "v nabídce je jídlo i nesmysly")
			for id: String in offer:
				ok(not seen.has(id), "%s se opakuje" % id)
				seen.append(id)
			_pick([0, 1, 2], [0, 1, 3])
			_next()
			if not g.result().is_empty():
				break


func test_no_agreement_on_places_works() -> void:
	for seed in 50:
		_new(seed)
		var a: Array = g.view_for(0).order
		var b: Array = g.view_for(1).order
		for i in a.size():
			ok(a[i] != b[i])
		ok(a != _offer() and b != _offer(), "ani PC nenapovídá pořadí")


func test_choice_is_secret() -> void:
	_new()
	var before := var_to_str(g.view_for(0))
	var pc := var_to_str(_pc())
	g.handle_input(1, {pick = _offer().slice(2, 5)})
	for who: int in [0, Minigame.PC]:
		var v := g.view_for(who)
		eq(v.answered, [false, true])
		v.answered = [false, false]
		eq(var_to_str(v), before if who == 0 else pc, "kromě toho, že je vybráno, se nic nezmění")


func test_nonsense_is_ignored() -> void:
	_new()
	var o := _offer()
	for junk: Variant in [null, 3, "salam", [], [o[0]], [o[0], o[1]], [o[0], o[0], o[1]], [o[0], o[1], "beton"], [o[0], o[1], 7], o.slice(0, 4)]:
		g.handle_input(0, {pick = junk})
	eq(_pc().answered, [false, false])
	g.handle_input(0, {pick = o.slice(0, 3)})
	g.handle_input(0, {pick = o.slice(3, 6)})
	eq(g.view_for(0).mine, o.slice(0, 3), "objednávka se nemění")


func test_ends_without_a_touch() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		g.tick(0.1)
		time += 0.1
	eq(g.result(), {success = false})
	ok(time <= 60.0, "trvalo %.0f s" % time)


func test_never_longer_than_a_minute() -> void:
	ok(3 * (Logic.SECONDS + Logic.SHOW_SECONDS) <= 60.0)


func test_every_topping_has_a_model_and_a_small_picture() -> void:
	eq(Logic.FOOD.size(), 15)
	eq(Logic.STRANGE.size(), 9)
	for id: String in Logic.FOOD + Logic.STRANGE:
		var path := "res://ui/obrazky/vec_%s.webp" % id
		ok(ResourceLoader.exists(path), path)
		if FileAccess.file_exists(path):
			ok(FileAccess.get_file_as_bytes(path).size() <= 15 * 1024, "%s je moc velký" % path)


## Každou ze tří přísad hráč s danou šancí vezme z těch, co by napadly každého, jinak cokoli.
func _success_rate(taste: float) -> float:
	var won := 0
	for seed in 600:
		_new(seed)
		while g.result().is_empty():
			var picks := [0, 1].map(func(_p: int) -> Array:
				var out := range(3).filter(func(_i: int) -> bool: return rng.randf() < taste)
				var rest := Minigame.shuffled(range(8).filter(func(i: int) -> bool: return not out.has(i)), rng)
				return out + rest.slice(0, 3 - out.size()))
			_pick(picks[0], picks[1])
			_next()
		won += int(g.result().success)
	return won / 600.0


func test_decent_pair_succeeds_about_every_other_time() -> void:
	var blind := _success_rate(0.0)
	var decent := _success_rate(0.57)
	print("     pizza: naslepo %.0f %%, slušná dvojice %.0f %%" % [blind * 100, decent * 100])
	ok(blind < 0.25)
	ok(decent > 0.5 and decent < 0.65)


# --- Scéna a telefon ---

func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("pizza")
	tree.root.add_child(s)
	s.show_view(_pc())
	return s


func test_covers_hide_the_order_until_the_reveal() -> void:
	_new()
	var s := _scene()
	g.handle_input(0, {pick = _offer().slice(0, 3)})
	s.show_view(_pc())
	ok(s._covers[0].visible and not s._pies[0].visible)
	ok(s._pies[0].pieces.is_empty(), "pod poklopem není nic, co by šlo zahlédnout")
	s.free()


func test_reveal_ends_with_the_shared_toppings() -> void:
	_new()
	var s := _scene()
	var offer := _offer()
	_pick([0, 1, 2], [2, 0, 5])
	s.show_view(_pc())
	eq(s._pies[0].pieces.keys(), offer.slice(0, 3))
	ok(not s._common.visible, "napřed je vidět, co kdo chtěl")
	await tree.create_timer(3.9).timeout
	s.show_view(_pc())
	ok(s._common.visible and not s._pies[0].visible)
	eq(s._common.pieces.keys(), [offer[0], offer[2]])
	s.free()


func test_scene_opened_at_the_end_shows_the_last_pizza() -> void:
	_new()
	_pick([0, 1, 2], [0, 1, 2])
	_next()
	var offer := _offer()
	_pick([0, 1, 2], [0, 1, 3])
	_next()
	var s := _scene()
	eq(_pc().phase, "konec")
	ok(s._common.visible)
	eq(s._common.pieces.keys(), offer.slice(0, 2))
	ok(not s._covers[0].visible)
	s.free()
