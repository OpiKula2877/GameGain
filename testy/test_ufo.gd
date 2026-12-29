extends TestCase

const Logic := preload("res://minihry/ufo/logic.gd")
const Bot := preload("res://minihry/ufo/bot.gd")
const DT := 1.0 / 30.0

var g: Logic
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})


## Hraje se na prázdné louce, sedlák stojí v rohu a nehýbe se.
func _empty(handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(1, handicap)
	_wait(3.1)
	g._herd.cows.clear()
	g._herd.closed = true
	g._farmer.pos = Vector2(0, 90)
	g._farmer.asleep = true


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _wait(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _hover(player: int, at: Vector2) -> void:
	g._ships[player].pos = at
	g._ships[player].vel = Vector2.ZERO


func _cow(at: Vector2, fat := false) -> int:
	return g._herd.add(at, fat)


func _beam(player: int, on := true) -> void:
	g.handle_input(player, {beam = on})


## Kráva visí pod lodí.
func _load(player: int, at: Vector2, fat := false) -> void:
	_hover(player, at)
	_cow(at, fat)
	_beam(player)
	_wait(1.9 if fat else 1.4)
	_beam(player, false)
	eq(_pc().cargo[player], {fat = fat}, "naloženo")


# --- Paprsek ---

func test_holding_the_beam_lifts_the_cow() -> void:
	_empty()
	var id := _cow(Vector2(0, 1))
	_hover(0, Vector2(0.2, 1))
	_beam(0)
	_wait(0.5)
	ok(_pc().lift[0] > 0.2 and _pc().lift[0] < 0.9)
	ok(_pc().cows.has(id), "ještě ji nemá")
	_wait(0.9)
	eq(_pc().cargo[0], {fat = false})
	ok(not _pc().cows.has(id), "z louky zmizela")
	_beam(0, false)
	_wait(0.3)
	eq(_pc().cargo[0], {fat = false}, "naloženou drží i bez tlačítka")


func test_letting_go_drops_the_half_lifted_cow() -> void:
	_empty()
	var id := _cow(Vector2(0, 1))
	_hover(0, Vector2(0, 1))
	_beam(0)
	_wait(0.6)
	_beam(0, false)
	_wait(0.1)
	eq(_pc().lift[0], 0.0)
	eq(_pc().cows[id].holder, -1)
	eq(_pc().cargo[0], {})


func test_flying_away_loses_the_cow() -> void:
	_empty()
	_cow(Vector2(0, 1))
	_hover(0, Vector2(0, 1))
	_beam(0)
	_wait(0.4)
	g.handle_input(0, {x = 1.0, y = 0.0})
	_wait(1.3)
	eq(_pc().cargo[0], {}, "kdo nevisí na místě, nic nezvedne")


func test_one_cow_belongs_to_one_beam() -> void:
	_empty()
	_cow(Vector2(0, 1))
	_hover(0, Vector2(-0.3, 1))
	_beam(0)
	_wait(0.3)
	_hover(1, Vector2(0.5, 1.0))
	_beam(1)
	_wait(0.2)
	eq(_pc().lift[1], 0.0)


func test_cow_taken_at_the_same_moment_is_not_always_player_zeros() -> void:
	var got := [0, 0]
	for seed in 40:
		_empty()
		rng.seed = seed
		_cow(Vector2(0, 1))
		# Lodě se nesmějí srazit, proto se paprsky jen dotýkají.
		_hover(0, Vector2(-0.8, 1))
		_hover(1, Vector2(0.8, 1))
		_beam(0)
		_beam(1)
		g.tick(DT)
		g.tick(DT)
		for p in 2:
			got[p] += int(_pc().lift[p] > 0.0)
	ok(mini(got[0], got[1]) > 8, "rozdělení %s" % [got])


# --- Doprava ---

func test_delivery_scores_and_fat_cow_counts_twice() -> void:
	for p in 2:
		_empty()
		_load(p, Vector2(0, 1), false)
		_hover(p, Logic.pad(p))
		_wait(0.2)
		eq(_pc().scores[p], 1)
		eq(_pc().cargo[p], {})
		_load(p, Vector2(0, 1), true)
		_hover(p, Logic.pad(p))
		_wait(0.2)
		eq(_pc().scores[p], 3)
		eq(_pc().scores[1 - p], 0)


func _distance(cargo: String, handicap: Array[float] = [0.0, 0.0]) -> float:
	_empty(handicap)
	if cargo != "":
		_load(0, Vector2(-4, 1), cargo == "fat")
	_hover(0, Vector2(-4, -3))
	g.handle_input(0, {x = 1.0, y = 0.0})
	_wait(1.2)
	return _pc().pos[0].x + 4.0


func test_cargo_makes_the_ship_sluggish() -> void:
	var free := _distance("")
	var one := _distance("one")
	var fat := _distance("fat")
	ok(one < free * 0.8 and fat < one * 0.85, "ulétl %.1f, s krávou %.1f, s vykrmenou %.1f" % [free, one, fat])
	ok(fat > free * 0.3, "ale pořád letí")


func test_ship_has_inertia() -> void:
	_empty()
	_hover(0, Vector2(-4, 2))
	g.handle_input(0, {x = 1.0, y = 0.0})
	_wait(0.6)
	g.handle_input(0, {x = 0.0, y = 0.0})
	var at: float = _pc().pos[0].x
	_wait(0.5)
	ok(_pc().pos[0].x > at + 0.8, "bez plynu ještě dojíždí")


func test_handicap_makes_the_ship_faster() -> void:
	var plain := _distance("")
	var helped := _distance("", [0.1, 0.0])
	ok(helped > plain * 1.06 and helped < plain * 1.14)


# --- Srážky a sedlák ---

func test_ram_knocks_the_cow_out() -> void:
	for p in 2:
		_empty()
		_load(p, Vector2(1, 1))
		_hover(1 - p, Vector2(-2.5, 1))
		g._ships[1 - p].vel = Vector2(7, 0)
		g.handle_input(1 - p, {x = 1.0, y = 0.0})
		_wait(0.8)
		eq(_pc().cargo[p], {})
		eq(_pc().lost[p], 1)
		eq(_pc().cows.size(), 1, "kráva leží na louce")


func test_gentle_touch_does_nothing() -> void:
	_empty()
	_load(0, Vector2(1, 1))
	_hover(1, Vector2(-0.8, 1))
	g.handle_input(1, {x = 0.25, y = 0.0})
	_wait(0.5)
	eq(_pc().cargo[0], {fat = false})


func test_nobody_can_guard_the_rivals_pad() -> void:
	_empty()
	_hover(0, Logic.pad(1))
	g.handle_input(0, {x = 1.0, y = 0.0})
	_wait(1.5)
	ok(_pc().pos[0].distance_to(Logic.pad(1)) > Logic.SHIELD * 0.8, "štít ho vytlačí: %s" % _pc().pos[0])


func test_farmer_stabs_only_a_low_ship() -> void:
	_empty()
	g._farmer.asleep = false
	g._farmer.pos = Vector2(0, 1.2)
	_hover(0, Vector2(0, 1))
	_wait(1.5)
	eq(_pc().stabbed, [0, 0], "vysoko nedosáhne")
	_empty()
	_load(0, Vector2(0, 1))
	g._farmer.asleep = false
	g._farmer.pos = Vector2(0.4, 1.4)
	_wait(Logic.Farmer.WINDUP * 0.5)
	ok(_pc().farmer.windup > 0.0, "napřáhne se, je čas uletět")
	eq(_pc().stabbed, [0, 0])
	_wait(1.0)
	eq(_pc().stabbed, [1, 0])
	eq(_pc().cargo[0], {})
	ok(_pc().stun[0])


func test_farmer_is_slower_than_a_loaded_ship() -> void:
	_empty()
	_load(0, Vector2(0, 1), true)
	g._farmer.asleep = false
	g._farmer.pos = Vector2(1.6, 1)
	g.handle_input(0, {x = -1.0, y = 0.0})
	_wait(1.5)
	eq(_pc().stabbed, [0, 0])


# --- Louka ---

func test_meadow_starts_the_same_for_both() -> void:
	for seed in 30:
		_new(seed)
		var places: Array = _pc().cows.values().map(func(c: Dictionary) -> Vector2: return c.pos)
		ok(places.size() >= 4)
		for at: Vector2 in places:
			ok(places.any(func(o: Vector2) -> bool: return o.distance_to(Vector2(-at.x, at.y)) < 0.01), "%s nemá protějšek" % at)
			ok(at.distance_to(Logic.pad(0)) > Logic.SHIELD + 0.5)


func test_new_cows_keep_coming() -> void:
	_new()
	_wait(3.1)
	g._herd.cows.clear()
	_wait(4.0)
	ok(_pc().cows.size() >= 2, "louka nezůstane prázdná")
	_wait(20.0)
	for c: Dictionary in _pc().cows.values():
		ok(absf(c.pos.x) <= Logic.FIELD.x / 2.0 and absf(c.pos.y) <= Logic.FIELD.y / 2.0, "kráva utekla: %s" % c.pos)
	ok(_pc().cows.values().any(func(c: Dictionary) -> bool: return c.fat), "přišla i vykrmená")


# --- Konec ---

func test_each_player_can_win_and_equal_is_a_draw() -> void:
	for scores: Array in [[2, 1], [1, 2], [2, 2]]:
		_empty()
		g._rounds.scores.assign(scores)
		eq(g.result(), {})
		_wait(51.0)
		eq(g.result(), {winner = -1 if scores[0] == scores[1] else int(scores[1] > scores[0])})


func test_ends_without_a_touch() -> void:
	for seed in 6:
		_new(seed)
		var time := 0.0
		while g.result().is_empty() and time < 100.0:
			g.tick(DT)
			time += DT
		ok(time <= 55.0, "trvalo %.1f s" % time)
		eq(g.result(), {winner = -1})


func test_nonsense_and_early_input() -> void:
	_new()
	g.handle_input(0, {x = 1.0, y = 0.0, beam = true})
	var at: Vector2 = _pc().pos[0]
	_wait(2.0)
	eq(_pc().pos[0], at, "před startem se nelétá")
	g.handle_input(0, {x = NAN, y = INF, beam = "ano"})
	g.handle_input(1, {beam = 1, x = "a"})
	_wait(1.2)
	ok(_pc().beam[0] and not _pc().beam[1], "nesmysl nic nemění, držené tlačítko platí od startu")
	g.handle_input(1, {x = 900.0, y = -900.0})
	_wait(3.0)
	ok(_pc().pos[1].is_finite() and absf(_pc().pos[1].y) < 5.0)


func test_phone_gets_only_what_it_shows() -> void:
	_new()
	var v := g.view_for(0)
	for key in ["phase", "scores", "lift", "loaded", "lost", "stabbed"]:
		ok(v.has(key), key)
	ok(not v.has("cows") and not v.has("pos"))


# --- Vyvážení ---

func _match(seed: int, skills: Array) -> Dictionary:
	_new(seed)
	var random := RandomNumberGenerator.new()
	random.seed = seed + 500
	var bots := [Bot.new(0, skills[0]), Bot.new(1, skills[1])]
	for b: MinigameBot in bots:
		b._rng = random
	var step := 0
	while g.result().is_empty():
		step += 1
		if step % 2 == 0:
			var v := _pc()
			for p in 2:
				g.handle_input(p, bots[p].play(v, DT * 2.0))
		g.tick(DT)
	return {winner = g.result().winner, scores = g._rounds.scores, lost = g._lost, stabbed = g._stabbed}


func test_better_player_wins() -> void:
	var even := [0, 0, 0]
	var cows := 0
	var lost := 0
	var stabbed := 0
	for seed in 40:
		var m := _match(seed, [0.6, 0.6])
		even[m.winner] += 1
		cows += m.scores[0] + m.scores[1]
		lost += m.lost[0] + m.lost[1]
		stabbed += m.stabbed[0] + m.stabbed[1]
	var better := 0
	for seed in 40:
		var good := seed % 2
		var m := _match(seed + 100, [0.95, 0.15] if good == 0 else [0.15, 0.95])
		better += int(m.winner == good)
	print("     ufo: vyrovnaní %s (0, 1, remíza), za hru bodů %.1f, vyklepnuto %.1f, píchnuto %.1f, lepší vyhrál %d ze 40"
			% [even, cows / 40.0, lost / 40.0, stabbed / 40.0, better])
	ok(mini(even[0], even[1]) >= 11, "strany jsou rovné: %s" % [even])
	ok(even[2] <= 9)
	ok(better >= 27, "lepší vyhrál jen %d" % better)
	ok(cows / 40.0 > 5.0 and cows / 40.0 < 22.0)
	ok(lost / 40.0 > 0.8, "srážky mají smysl")


# --- Scéna a telefon ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("ufo")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_empty()
	_load(0, Vector2(-2, 1), true)
	_cow(Vector2(3, 2))
	g._rounds.scores = [3, 1]
	g._lost = [2, 2] as Array[int]
	var s := await _screen()
	ok(s._ships[0].cow.visible and not s._ships[1].cow.visible, "kráva visí pod lodí 0")
	eq(s._cows.size(), 1)
	eq(s._pens.map(func(pen: Node3D) -> int: return pen.get_child_count()), [3, 1], "ohrada ukazuje skóre")
	eq(s._shake, 0.0, "staré srážky obrazovkou netřesou")
	s.queue_free()


func test_phone_flies_and_beams_with_two_thumbs() -> void:
	_empty()
	var s: PadGame = MinigameRegistry.phone_screen("ufo")
	s.input.connect(func(d: Dictionary) -> void: g.handle_input(0, d))
	_beam(0)
	tree.root.add_child(s)
	s.size = Vector2(680, 320)
	s.show_view(g.view_for(0).merged({me = 0}))
	await tree.process_frame
	await tree.process_frame
	g.tick(DT)
	ok(not _pc().beam[0], "po návratu z pauzy paprsek sám nesvítí")
	s.stick.moved.emit(Vector2.RIGHT)
	s.button.pressed_down.emit()
	_wait(0.4)
	ok(_pc().beam[0] and _pc().vel[0].x > 0.5)
	s.button.released.emit(0.4)
	g.tick(DT)
	ok(not _pc().beam[0])
	s.queue_free()
	await tree.process_frame
