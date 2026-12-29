extends TestCase

const Logic := preload("res://minihry/kocour/logic.gd")
const DT := 1.0 / 30.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0], memory := {}) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap, data = memory})


func _start(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(seed, handicap)
	_wait_for("hra")


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _wait_for(phase: String) -> void:
	for i in 6000:
		if _pc().phase == phase:
			return
		g.tick(DT)
	ok(false, "nepřišla fáze " + phase)


## Postaví kocoura a myš. Sýry zmizí, ať nepřekážejí.
func _put(cat: Vector2, facing: Vector2, mouse: Vector2) -> void:
	g._cheeses.clear()
	g._cat.pos = cat
	g._cat.facing = facing.normalized()
	g._mouse.pos = mouse
	g._safe = 0.0


func _mouse_player() -> int:
	return _pc().mouse_player


# --- Byt ---

func test_flat_is_connected_for_both() -> void:
	for role in ["kocour", "mys"]:
		var nav := KocourFlat.nav(role)
		var start := KocourFlat.cell(KocourFlat.CAT_START if role == "kocour" else KocourFlat.HOLES[0])
		for spot: Vector2 in KocourFlat.SPOTS:
			ok(not nav.get_id_path(start, KocourFlat.cell(spot)).is_empty(), "%s dojde k sýru %s" % [role, spot])
		if role == "mys":
			for hole: Vector2 in KocourFlat.HOLES:
				ok(not nav.get_id_path(start, KocourFlat.cell(hole)).is_empty(), "z díry %s se dá ven" % hole)


func test_mouse_slips_where_the_cat_cannot() -> void:
	var under := KocourFlat.LOW[0].get_center()
	eq(KocourFlat.push_out(under, Logic.MOUSE_RADIUS, false), under, "pod nábytkem se myš schová")
	ok(KocourFlat.push_out(under, Logic.CAT_RADIUS, true) != under, "kocour ne")
	ok(KocourFlat.covered(under))
	for hole: Vector2 in KocourFlat.WALL_HOLES:
		eq(KocourFlat.push_out(hole, Logic.MOUSE_RADIUS, false), hole, "dírou ve zdi myš proleze")
		ok(KocourFlat.push_out(hole, Logic.CAT_RADIUS, true).distance_to(hole) > 0.2, "kocour ne")


func test_nobody_walks_through_walls() -> void:
	for seed in 6:
		_start(seed)
		for i in 700:
			if i % 10 == 0:
				for p in 2:
					var way := Vector2.from_angle(rng.randf() * TAU)
					g.handle_input(p, {x = way.x, y = way.y, live = true})
					if rng.randf() < 0.3:
						g.handle_input(p, {fire = true})
			g.tick(0.2 if i % 60 == 0 else DT)
			for body: Dictionary in [g._cat, g._mouse]:
				var cat: bool = body == g._cat
				var radius := Logic.CAT_RADIUS if cat else Logic.MOUSE_RADIUS
				ok(KocourFlat.push_out(body.pos, radius, cat).distance_to(body.pos) < 0.04, "ve zdi %s" % body.pos)
		if failures.size() > 3:
			return


# --- Kdo koho vidí ---

func test_mouse_shows_only_in_the_cone() -> void:
	_start()
	_put(Vector2(-1.8, -1.6), Vector2.RIGHT, Vector2(1.0, -1.6))
	g._tick_sight()
	ok(_pc().mouse != null, "v kuželu ji vidí oba")
	_put(Vector2(-1.8, -1.6), Vector2.LEFT, Vector2(1.0, -1.6))
	g._tick_sight()
	eq(_pc().mouse, null, "za zády ne")
	_put(Vector2(-1.8, -1.6), Vector2.RIGHT, Vector2(4.4, -1.6))
	g._tick_sight()
	eq(_pc().mouse, null, "daleko nebo za zdí ne")
	_put(Vector2(0, -1.7), Vector2.DOWN, KocourFlat.LOW[0].get_center())
	g._tick_sight()
	eq(_pc().mouse, null, "pod nábytkem ne")


func test_lamp_gives_the_mouse_away() -> void:
	_start()
	for lamp: Vector3 in KocourFlat.LAMPS:
		_put(Vector2(6.6, 3.2), Vector2.DOWN, Vector2(lamp.x, lamp.y))
		g._tick_sight()
		ok(_pc().mouse != null, "ve světle %s je vidět" % lamp)


func test_noise_gives_only_the_place() -> void:
	_start()
	_put(Vector2(5, 2.8), Vector2.DOWN, Vector2(-6.3, 1.8))
	var p := _mouse_player()
	g.handle_input(p, {x = 1.0, y = 0.0})
	_run(0.2)
	eq(_pc().noises, 0, "chůze je potichu")
	g.handle_input(p, {fire = true})
	_run(0.1)
	eq(_pc().mouse, null)
	ok(_pc().noises > 0, "úprk je slyšet")
	ok(_pc().noise_at.distance_to(g._mouse.pos) < 1.2)


## Hledá v pohledu cokoli, z čeho by šla vyčíst poloha myši.
func _leaks(v: Variant, at: Vector2) -> bool:
	if v is Vector2:
		return v.distance_to(at) < 0.6
	if v is Dictionary:
		for key: Variant in v:
			if _leaks(v[key], at):
				return true
	if v is Array:
		for one: Variant in v:
			if _leaks(one, at):
				return true
	return false


func test_hidden_mouse_leaks_nowhere() -> void:
	_start()
	var m := _mouse_player()
	var hidden := 0
	for i in 600:
		if g.result().is_empty() and _pc().phase == "hra":
			if i % 15 == 0:
				var way := Vector2.from_angle(rng.randf() * TAU)
				g.handle_input(m, {x = way.x, y = way.y})
				g.handle_input(1 - m, {x = -way.y, y = way.x})
			g.tick(DT)
			var cat_view := g.view_for(1 - m)
			for key in ["mouse", "map", "seen", "pos"]:
				ok(not cat_view.has(key), "telefon kocoura nezná " + key)
			ok(not _leaks(cat_view, g._mouse.pos), "telefon kocoura prozradil myš")
			if _pc().mouse == null:
				hidden += 1
				var v := _pc()
				# Sýry, díry po posledním chycení a hluk jsou veřejné. Vlastní poloha myši nesmí být nikde.
				v.erase("cheeses")
				v.erase("noise_at")
				v.erase("eaten_at")
				v.erase("caught_at")
				v.erase("cat")
				ok(not _leaks(v, g._mouse.pos), "PC prozradilo myš")
		if failures.size() > 3:
			return
	ok(hidden > 150, "myš je většinou schovaná: %d" % hidden)


func test_view_does_not_tell_when_the_mouse_hides_under_furniture() -> void:
	_start()
	_put(Vector2(5, 2.8), Vector2.DOWN, KocourFlat.LOW[0].get_center())
	g._tick_sight()
	var under := var_to_str(g.view_for(1 - _mouse_player())) + var_to_str(_pc())
	_put(Vector2(5, 2.8), Vector2.DOWN, Vector2(-6.3, 1.8))
	g._tick_sight()
	eq(var_to_str(g.view_for(1 - _mouse_player())) + var_to_str(_pc()), under, "pohledy jsou do puntíku stejné")


func test_mouse_player_sees_self_and_cat_on_the_phone() -> void:
	_start()
	_put(Vector2(5, 2.8), Vector2.DOWN, Vector2(-6.3, 1.8))
	g._tick_sight()
	var map: Dictionary = g.view_for(_mouse_player()).map
	ok(map.me.distance_to(g._mouse.pos) < 0.05)
	ok(map.cat.distance_to(g._cat.pos) < 0.05)
	eq(map.seen, false)


# --- Sýr a chycení ---

func test_nibbling_takes_time_and_gives_a_point() -> void:
	_start()
	var m := _mouse_player()
	_put(Vector2(5, 2.8), Vector2.DOWN, Vector2(-6.3, 1.8))
	g._cheeses.append({id = 90, pos = Vector2(-6.3, 1.8), bite = 0.0})
	_run(Logic.NIBBLE * 0.5)
	eq(_pc().scores[m], 0)
	ok(_pc().cheeses[0].bite > 0.2, "okusování je vidět")
	_run(Logic.NIBBLE)
	eq(_pc().scores[m], 1)
	eq(_pc().eaten, 1)
	ok(not _pc().cheeses.any(func(c: Dictionary) -> bool: return c.id == 90))


func test_there_is_always_enough_cheese() -> void:
	_start()
	for i in 20:
		eq(_pc().cheeses.size(), Logic.CHEESES)
		var seen := {}
		for c: Dictionary in _pc().cheeses:
			seen[c.pos] = true
		eq(seen.size(), Logic.CHEESES, "každý leží jinde")
		g._eat(g._cheeses[i % Logic.CHEESES])


func test_caught_mouse_pays_two_cheeses_and_starts_in_a_hole() -> void:
	_start()
	var m := _mouse_player()
	g._rounds.scores[m] = 3
	_put(Vector2(-0.6, -1.6), Vector2.RIGHT, Vector2(0.0, -1.6))
	g.tick(DT)
	eq(_pc().caught, 1)
	eq(_pc().scores[m], 1)
	eq(_pc().mouse, null)
	_run(Logic.DOWN_SECONDS + 0.1)
	ok(KocourFlat.HOLES.any(func(h: Vector2) -> bool: return h.distance_to(g._mouse.pos) < 0.3), "leze z díry")
	ok(g._mouse.pos.distance_to(g._cat.pos) > 4.0, "daleko od kocoura")
	g._catch()
	g._catch()
	eq(_pc().scores[m], 0, "pod nulu se nejde")


func test_cat_cannot_reach_under_furniture() -> void:
	_start()
	var low := KocourFlat.LOW[0]
	_put(Vector2(low.get_center().x, low.position.y - Logic.CAT_RADIUS - 0.01), Vector2.DOWN, Vector2(low.get_center().x, low.position.y + 0.05))
	_run(0.3)
	eq(_pc().caught, 0)


func test_pounce_is_longer_than_a_step_and_needs_rest() -> void:
	_start()
	var c := 1 - _mouse_player()
	_put(Vector2(-1.8, -1.6), Vector2.RIGHT, Vector2(-6.3, 1.8))
	g.handle_input(c, {fire = true})
	_run(0.35)
	ok(g._cat.pos.x > 0.2, "skok doletí daleko: %.1f" % g._cat.pos.x)
	eq(_pc().pounces, 1)
	g.handle_input(c, {fire = true})
	eq(_pc().pounces, 1, "další skok až po odpočinku")
	ok(g.view_for(c).charge < 1.0)
	_run(Logic.CAT_REST)
	g.handle_input(c, {fire = true})
	eq(_pc().pounces, 2)


# --- Role a výsledek ---

func test_roles_swap_and_both_halves_are_the_same() -> void:
	for seed in 10:
		_start(seed)
		var m := _mouse_player()
		var first := _layout()
		_wait_for("ukaz")
		_wait_for("hra")
		eq(_mouse_player(), 1 - m)
		eq(_layout(), first, "oba mají stejné sýry, díru i čas")


func _layout() -> Array:
	return [g._cat.pos, g._mouse.pos, _pc().cheeses.map(func(c: Dictionary) -> Vector2: return c.pos), _pc().left]


func test_new_cheese_comes_in_the_same_order() -> void:
	_start(4)
	var order := func() -> Array:
		var out := []
		for i in 6:
			g._eat(g._cheeses[0])
			out.append(g._cheeses[-1].pos)
		return out
	var first: Array = order.call()
	_wait_for("ukaz")
	_wait_for("hra")
	eq(order.call(), first)


func test_first_mouse_changes_next_time() -> void:
	var memory := {}
	_new(1, [0.0, 0.0] as Array[float], memory)
	var first := _mouse_player()
	_new(2, [0.0, 0.0] as Array[float], memory)
	eq(_mouse_player(), 1 - first)
	memory.last_mouse = "nesmysl"
	_new(2, [0.0, 0.0] as Array[float], memory)
	ok(_mouse_player() in [0, 1])


func test_more_cheese_wins() -> void:
	for p in 2:
		_start()
		g._rounds.scores[p] = 2
		_wait_for("konec")
		eq(g.result(), {winner = p})


func test_untouched_game_is_a_draw_and_ends() -> void:
	for step: float in [DT, 0.7, 5.0]:
		_new(3)
		var time := 0.0
		while g.result().is_empty() and time < 200.0:
			g.tick(step)
			time += step
		eq(g.result(), {winner = -1})
		ok(time < 70.0, "trvalo %.1f s" % time)


func test_nonsense_input() -> void:
	_new()
	for data: Dictionary in [{x = NAN, y = INF}, {fire = 3}, {fire = "ano", x = []}, {x = 900.0}, {fire = null}]:
		g.handle_input(0, data)
		g.handle_input(1, data)
	_wait_for("hra")
	_run(1.0)
	ok(g._cat.pos.is_finite() and g._mouse.pos.is_finite())
	eq(_pc().pounces, 0)


func test_handicap_makes_faster() -> void:
	var walk := func(help: float) -> float:
		_new(1)
		var c := 1 - _mouse_player()
		var h: Array[float] = [0.0, 0.0]
		h[c] = help
		_start(1, h)
		_put(Vector2(-1.8, -1.6), Vector2.RIGHT, Vector2(-6.3, 1.8))
		g.handle_input(c, {x = 1.0, y = 0.0})
		_run(0.6)
		return g._cat.pos.x + 1.8
	ok(walk.call(0.1) > walk.call(0.0) * 1.05)


# --- Vyváženost ---

func _match(skills: Array, seed: int, first: int) -> Dictionary:
	_new(seed, [0.0, 0.0] as Array[float], {last_mouse = 1 - first})
	var bots := [KocourBot.new(0, skills[0], seed), KocourBot.new(1, skills[1], seed + 1000)]
	var time := 0.0
	var step := 0
	var out := {caught = 0, eaten = 0, seen = 0, played = 0}
	while g.result().is_empty():
		step += 1
		if step % 3 == 0:
			for i in 2:
				var b: KocourBot = bots[(i + seed) % 2]
				for data: Dictionary in b.play(_pc(), g.view_for(b.me)):
					g.handle_input(b.me, data)
			if _pc().phase == "hra":
				out.played += 1
				out.seen += int(_pc().mouse != null)
		g.tick(DT)
		time += DT
	out.merge({winner = g.result().winner, time = time, scores = _pc().scores}, true)
	out.caught = _pc().caught
	out.eaten = _pc().eaten
	return out


func _matches(skills: Array, count: int, first := -1) -> Dictionary:
	var out := {wins = [0, 0, 0], cheese = 0.0, caught = 0.0, seen = 0.0, final = 0.0, first = [0, 0]}
	for seed in count:
		var mouse: int = first if first >= 0 else seed % 2
		var m := _match(skills, seed, mouse)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		if m.winner >= 0:
			out.first[0 if m.winner == mouse else 1] += 1
		out.cheese += m.eaten / float(count * 2)
		out.caught += m.caught / float(count * 2)
		out.final += (m.scores[0] + m.scores[1]) / float(count * 2)
		out.seen += m.seen / float(m.played * count)
	return out


func test_better_player_wins_and_order_is_fair() -> void:
	var same := _matches([0.6, 0.6], 40)
	var left := _matches([0.85, 0.35], 24)
	var right := _matches([0.35, 0.85], 24)
	print("     kocour stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	ok(mini(same.wins[0], same.wins[1]) >= 9, "hráči mají stejnou šanci: %s" % [same.wins])
	ok(mini(same.first[0], same.first[1]) >= 9, "na pořadí rolí nezáleží: %s" % [same.first])
	ok(same.wins[2] <= 12, "remíz není moc: %d" % same.wins[2])
	ok(left.wins[0] >= 15 and right.wins[1] >= 15, "lepší hráč většinou vyhraje")
	ok(same.cheese > 2.5 and same.cheese < 9.0, "sýrů za poločas %.1f" % same.cheese)
	ok(same.caught > 0.4 and same.caught < 3.0, "chycení za poločas %.1f" % same.caught)


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_start()
	var m := _mouse_player()
	g._rounds.scores[m] = 3
	_put(Vector2(5, 2.8), Vector2.DOWN, Vector2(-6.3, 1.8))
	g._caught = 2
	g._tick_sight()
	var s: SceneScreen = MinigameRegistry.pc_screen("kocour")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	ok(not s._rooms._ceiling.visible, "je zhasnuto hned")
	for i in 30:
		s._process(0.05)
	ok(not s._actors[m].visible, "schovaná myš se nekreslí")
	eq(s._lying, 0.0, "staré chycení se nepřehrává")
	eq(s._actors[m].role, "mys")
	eq(s._actors[1 - m].role, "kocour")
	ok(s._actors[1 - m].pawn.position.distance_to(Vector3(5, 0, 2.8)) < 0.3)
	_put(Vector2(-1.8, -1.6), Vector2.RIGHT, Vector2(1.0, -1.6))
	g._tick_sight()
	s.show_view(_pc())
	for i in 10:
		s._process(0.05)
	ok(s._actors[m].visible, "ve světle je vidět")
	s.queue_free()
	await tree.process_frame


func test_phone_shows_the_map_only_to_the_mouse() -> void:
	_start()
	var m := _mouse_player()
	for p in 2:
		var s: PadGame = MinigameRegistry.phone_screen("kocour")
		var sent := []
		s.input.connect(func(d: Dictionary) -> void: sent.append(d))
		tree.root.add_child(s)
		s.show_view(g.view_for(p).merged({me = p}))
		await tree.process_frame
		eq(s._map.visible, p == m)
		eq(s.button.text, "ÚPRK" if p == m else "SKOK")
		s.button.pressed_down.emit()
		eq(sent[-1], {fire = true})
		s.queue_free()
		await tree.process_frame
