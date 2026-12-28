extends TestCase

const Logic := preload("res://minihry/nalet/logic.gd")

var g: Minigame


func _new(seed := 4, handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = handicap})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		g.tick(1.0 / 60.0)


func test_pigeon_follows_the_stick_and_stays_inside() -> void:
	_new()
	_run(Logic.READY + 0.1)
	var x: float = _pc().birds[0].x
	g.handle_input(0, {x = 1.0, y = 0.0})
	_run(0.5)
	ok(_pc().birds[0].x > x + 1.0)
	_run(6.0)
	ok(_pc().birds[0].x <= Logic.HALF.x, "nevyletí z obrazu")
	g.handle_input(0, {x = 400.0, y = -90.0})
	_run(0.5)
	ok(_pc().speed[0].length() <= Logic.SPEED + 0.01, "nesmyslně velká páka nezrychlí")


func test_drop_flies_on_and_scores() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g._targets.clear()
	g._targets.append({id = 900, kind = "auto", at = Vector2(0, 0), move = Vector2.ZERO, dirty = -1})
	g._birds[0] = Vector2(0, 0)
	g.handle_input(0, {drop = true})
	eq(_pc().drops.size(), 1)
	_run(0.7)
	eq(_pc().scores, [2, 0])
	eq(_pc().targets[0].dirty, 0, "auto už je hotové")
	_run(1.0)
	g._birds[1] = Vector2(0, 0)
	g.handle_input(1, {drop = true})
	_run(0.7)
	eq(_pc().scores, [2, 0], "podruhé se neboduje")


func test_load_is_limited() -> void:
	_new()
	_run(Logic.READY + 0.1)
	for i in 10:
		g.handle_input(0, {drop = true})
	eq(_pc().drops.size(), Logic.LOAD)
	eq(g.view_for(0).load, 0)
	_run(Logic.RELOAD + 0.1)
	eq(g.view_for(0).load, 1, "zásoba se doplňuje")


func test_yard_is_never_empty() -> void:
	for seed in 10:
		_new(seed)
		_run(2.0)
		for i in 30:
			_run(1.0)
			var clean: Array = _pc().targets.filter(func(t: Dictionary) -> bool: return t.dirty < 0)
			ok(clean.size() >= 4, "čistých cílů %d" % clean.size())


func test_more_points_win() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g._scores.assign([3, 5])
	_run(40.0)
	eq(g.result(), {winner = 1})
	_new()
	_run(41.0)
	eq(g.result(), {winner = -1})


func test_nothing_happens_before_start() -> void:
	_new()
	g.handle_input(0, {drop = true})
	eq(_pc().drops.size(), 0)


func test_each_player_can_win_and_equal_scores_are_a_draw() -> void:
	for scores: Array in [[7, 2, 0], [2, 7, 1], [4, 4, -1]]:
		_new()
		_run(Logic.READY + 0.1)
		g._scores.assign([scores[0], scores[1]])
		_run(Logic.SECONDS)
		eq(_pc().phase, "ukaz")
		eq(g.result(), {}, "výsledek je napřed vidět")
		_run(Logic.SHOW_SECONDS)
		eq(g.result(), {winner = scores[2]})


func test_ends_without_a_touch_even_in_big_steps() -> void:
	for step: float in [0.02, 0.6, 5.0]:
		_new()
		var time := 0.0
		while g.result().is_empty() and time < 100.0:
			g.tick(step)
			time += step
		ok(time <= 60.0, "trvalo %.1f s" % time)
		eq(g.result(), {winner = -1})


func test_nonsense_input() -> void:
	_new()
	_run(Logic.READY + 0.1)
	for data: Dictionary in [{x = NAN, y = INF}, {x = "a", drop = "ano"}, {drop = 1}, {x = [], y = null}]:
		g.handle_input(0, data)
	_run(1.0)
	ok(_pc().birds[0].is_finite())
	eq(_pc().drops.size(), 0)
	eq(g.view_for(0).load, Logic.LOAD)


func test_birds_bump_and_bounce_off() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g._birds[0] = Vector2(-1.5, 0)
	g._birds[1] = Vector2(1.5, 0)
	g.handle_input(0, {x = 1.0, y = 0.0})
	g.handle_input(1, {x = -1.0, y = 0.0})
	var closest := INF
	for i in 60:
		g.tick(1.0 / 60.0)
		closest = minf(closest, _pc().birds[0].distance_to(_pc().birds[1]))
	ok(_pc().bumps >= 1)
	ok(closest > Logic.BIRD * 1.6, "holubi se neprolnou: %.2f" % closest)


func test_handicap_reloads_faster() -> void:
	var reload := func(help: float) -> float:
		_new(4, [help, 0.0] as Array[float])
		_run(Logic.READY + 0.1)
		for i in Logic.LOAD:
			g.handle_input(0, {drop = true})
		var time := 0.0
		while g.view_for(0).load == 0:
			g.tick(0.01)
			time += 0.01
		return time
	ok(reload.call(0.1) < reload.call(0.0) * 0.95)


func test_nobody_drives_or_walks_through_another() -> void:
	for seed in 12:
		_new(seed)
		for i in 380:
			_run(0.1)
			var on_road: Array = _pc().targets.filter(func(t: Dictionary) -> bool: return t.kind != "pradlo")
			for a in on_road.size():
				for b in range(a + 1, on_road.size()):
					var gap: Vector2 = (on_road[a].at - on_road[b].at).abs()
					var room := Vector2(0.7, 0.55) if on_road[a].kind == "chodec" else Vector2(2.7, 1.4)
					if gap.x < room.x and gap.y < room.y:
						ok(false, "seed %d, %.1f s: %s a %s jsou v sobě, %s" % [seed, i * 0.1, on_road[a].kind, on_road[b].kind, gap])
						return


func test_convertible_comes_exactly_once() -> void:
	for seed in 10:
		_new(seed)
		var seen := {}
		for i in 80:
			_run(0.5)
			for t: Dictionary in _pc().targets:
				if t.kind == "kabriolet":
					seen[t.id] = true
		eq(seen.size(), 1)


func test_phone_gets_no_scenery() -> void:
	_new()
	_run(Logic.READY + 1.0)
	var v := g.view_for(0)
	for key in ["phase", "scores", "load", "charge"]:
		ok(v.has(key), key)
	for key in ["targets", "drops", "birds", "splats"]:
		ok(not v.has(key), "%s telefon nepotřebuje" % key)


## Letí nad nejvýhodnější cíl a pouští, když by náklad dopadl dost blízko. skill je přesnost odhadu.
func _bot(p: int, skill: float, rng: RandomNumberGenerator) -> void:
	var v := _pc()
	var bird: Vector2 = v.birds[p]
	var speed: Vector2 = v.speed[p]
	var best := {}
	var best_worth := -INF
	for t: Dictionary in v.targets:
		if t.dirty >= 0 or absf(t.at.x) > Logic.HALF.x:
			continue
		var worth: float = Logic.KINDS[t.kind][0] * 1.6 - bird.distance_to(t.at) * 0.6
		if worth > best_worth:
			best_worth = worth
			best = t
	if best.is_empty():
		return
	var there: Vector2 = best.at + best.move * Logic.FLIGHT + Vector2(rng.randfn(), rng.randfn()) * (1.0 - skill)
	var way := (there - bird - speed * Logic.FLIGHT) * 0.9
	way = way.limit_length(1.0)
	g.handle_input(p, {x = way.x, y = way.y, live = true})
	var lands := bird + speed * Logic.FLIGHT
	if lands.distance_to(there) < Logic.KINDS[best.kind][1] * 0.8 and v.load[p] >= 1:
		g.handle_input(p, {drop = true})


## Odehraje partie dvou robotů: [výhry 0, výhry 1, remízy, průměr bodů 0, průměr bodů 1].
func _play(skills: Array, games: int) -> Array:
	var out := [0, 0, 0, 0.0, 0.0]
	var rng := RandomNumberGenerator.new()
	for seed in games:
		_new(seed)
		rng.seed = seed
		var step := 0
		while g.result().is_empty():
			step += 1
			if step % 4 == 0:
				for p in 2:
					_bot(p, skills[p], rng)
			g.tick(1.0 / 30.0)
		out[[2, 0, 1][g.result().winner + 1]] += 1
		for p in 2:
			out[3 + p] += _pc().scores[p] / float(games)
	return out


func test_better_player_usually_wins_and_sides_are_equal() -> void:
	var same := _play([0.6, 0.6], 60)
	var left := _play([0.75, 0.3], 40)
	var right := _play([0.3, 0.75], 40)
	print("     nalet: stejní %s, lepší vlevo %s, lepší vpravo %s" % [same, left, right])
	ok(mini(same[0], same[1]) >= 18, "strany jsou rovné: %s" % [same])
	ok(left[0] >= 28 and right[1] >= 28, "lepší hráč většinou vyhraje")
	ok(same[3] > 10.0 and same[3] < 60.0, "bodů je rozumně: %.1f" % same[3])


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_stains() -> void:
	_new()
	_run(Logic.READY + 1.0)
	g._targets[0].dirty = 1
	g._targets[0].since = g._time
	var s: SceneScreen = MinigameRegistry.pc_screen("nalet")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	var thing: Dictionary = s._things[g._targets[0].id]
	ok(thing.stain != null, "zaprasené prádlo je zaprasené i po výpadku")
	eq(thing.wobble, 0.0, "ale znovu se neplácá")
	_run(Logic.WASH)
	s.show_view(_pc())
	await tree.process_frame
	ok(not is_instance_valid(thing.stain), "čisté prádlo je zase bez fleku")
	s.queue_free()


func test_convertible_drives_through_and_goes_back_to_store() -> void:
	_new()
	var s: SceneScreen = MinigameRegistry.pc_screen("nalet")
	tree.root.add_child(s)
	var seen := false
	for i in 90:
		_run(0.4)
		s.show_view(_pc())
		seen = seen or s._convertible.get_parent() != s.world
		await tree.process_frame
	ok(seen, "kabriolet projel")
	eq(s._convertible.get_parent(), s.world)
	s.queue_free()


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	tree.root.push_input(e, true)


func test_phone_flies_and_drops_with_two_thumbs() -> void:
	_new()
	_run(Logic.READY + 0.1)
	var s: PadGame = MinigameRegistry.phone_screen("nalet")
	s.input.connect(func(d: Dictionary) -> void: g.handle_input(0, d))
	tree.root.add_child(s)
	s.size = Vector2(680, 320)
	s.show_view(g.view_for(0).merged({me = 0}))
	await tree.process_frame
	await tree.process_frame
	var left := s.stick.get_global_rect().get_center()
	_touch(0, left, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = left + Vector2(300, 0)
	tree.root.push_input(drag, true)
	s.stick._process(1.0)
	_touch(1, s.button.get_global_rect().get_center(), true)
	eq(_pc().drops.size(), 1)
	_touch(1, Vector2.ZERO, false)
	_run(0.4)
	ok(_pc().speed[0].x > 5.0, "holub při shozu letí dál")
	s.queue_free()
	await tree.process_frame
