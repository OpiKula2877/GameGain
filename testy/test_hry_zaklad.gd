extends TestCase
## Společná logika miniher: tajná volba, kola a aréna.

const EIGHT: Array[String] = ["a", "b", "c", "d", "e", "f", "g", "h"]

var rng := RandomNumberGenerator.new()


# --- Tajná volba ---

func _choice() -> SecretChoice:
	rng.seed = 5
	var c := SecretChoice.new(rng, 5, 3, 8.0, 3.0)
	c.offer(EIGHT)
	return c


func test_choice_stays_secret_until_both_answer() -> void:
	var c := _choice()
	c.handle(0, {pick = ["c"]})
	for who in [1, Minigame.PC]:
		var v := c.view(who)
		eq(v.answered, [true, false])
		ok(not v.has("choices"))
		eq(v.get("mine", []), [])
		ok(not var_to_str(v).contains("\"order_0\""))
	eq(c.view(0).mine, ["c"])
	c.handle(1, {pick = ["c"]})
	eq(c.view(1).phase, "odhaleni")
	eq(c.view(1).choices, [["c"], ["c"]])
	eq(c.view(1).points, 1)


func test_no_position_shows_the_same_picture_to_both() -> void:
	# Domluva „vždycky první zleva“ nesmí nikdy vyjít.
	for n in [2, 3, 8]:
		for i in 60:
			rng.seed = i
			var c := SecretChoice.new(rng, 5, 3, 8.0, 3.0)
			c.offer(EIGHT.slice(0, n))
			var a: Array = c.view(0).order
			var b: Array = c.view(1).order
			eq(a.size(), n)
			for k in n:
				ok(a[k] != b[k] and b.has(a[k]), "%s %s" % [a, b])
			ok(not c.view(Minigame.PC).has("order"))


func test_choice_ignores_nonsense_and_second_thoughts() -> void:
	var c := _choice()
	for bad: Variant in [null, "c", [], ["x"], ["a", "b"], [3], [null], {a = 1}]:
		c.handle(0, {pick = bad})
	c.handle(0, {})
	eq(c.view(0).answered, [false, false])
	c.handle(0, {pick = ["a"]})
	c.handle(0, {pick = ["b"]})
	eq(c.view(0).mine, ["a"])


func test_silence_is_not_a_match() -> void:
	var c := _choice()
	eq(c.tick(8.1), "odhaleni")
	eq(c.view(0).points, 0)
	eq(c.view(0).choices, [[], []])


func test_choice_rounds_end_as_soon_as_decided() -> void:
	var c := _choice()
	for i in 3:
		eq(c.result(), {})
		c.handle(0, {pick = ["a"]})
		c.handle(1, {pick = ["a"]})
		eq(c.tick(3.1), "kolo" if i < 2 else "konec")
	eq(c.result(), {success = true})
	c = _choice()
	for i in 3:
		c.tick(8.1)
		c.tick(3.1)
	eq(c.result(), {success = false}, "ze dvou zbylých kol už tři shody nebudou")


func test_choice_of_more_things_scores_common_ones() -> void:
	rng.seed = 1
	var c := SecretChoice.new(rng, 3, 4, 8.0, 3.0)
	c.count = 3
	c.best = 3
	c.score = func(a: Array, b: Array) -> int: return a.filter(func(x: String) -> bool: return b.has(x)).size()
	c.offer(EIGHT)
	c.handle(0, {pick = ["a", "a", "b"]})
	eq(c.view(0).answered, [false, false], "třikrát totéž není výběr tří věcí")
	c.handle(0, {pick = ["a", "b", "c"]})
	c.handle(1, {pick = ["c", "a", "h"]})
	eq(c.view(0).points, 2)
	eq(c.view(0).gain, 2)


# --- Kola ---

func test_rounds_to_two_wins() -> void:
	var r := Rounds.new(2, 3, 10.0, 2.0, 3.0)
	eq(r.view().phase, "pripravit")
	ok(not r.playing())
	r.win(0)
	eq(r.scores, [0, 0] as Array[int], "před startem se nevyhrává")
	eq(r.tick(3.1), "start")
	r.win(1)
	r.win(0)
	eq(r.scores, [0, 1] as Array[int], "kolo má jednoho vítěze")
	eq(r.view().last, 1)
	eq(r.tick(2.1), "kolo")
	eq(r.result(), {})
	r.tick(3.1)
	r.win(1)
	eq(r.tick(2.1), "konec")
	eq(r.result(), {winner = 1})


func test_rounds_run_out_of_time() -> void:
	var r := Rounds.new(2, 3, 10.0, 2.0, 3.0)
	var steps := 0
	while r.result().is_empty() and steps < 100:
		r.tick(1.0)
		steps += 1
	eq(r.result(), {winner = -1})
	ok(steps < 50, "bez dotyku to skončí samo")


func test_point_may_be_given_when_time_is_up() -> void:
	var r := Rounds.new(2, 3, 10.0, 2.0, 3.0)
	r.tick(3.1)
	eq(r.tick(10.1), "cas")
	r.win(0)
	eq(r.scores, [1, 0] as Array[int])


func test_single_timed_game_counts_points() -> void:
	var r := Rounds.new(0, 1, 30.0, 2.0, 3.0)
	r.add(0)
	r.tick(3.1)
	r.add(0, 2)
	r.add(1, 5)
	r.add(1, -9)
	eq(r.scores, [2, 0] as Array[int], "pod nulu body nejdou")
	r.tick(30.1)
	r.add(1, 10)
	r.tick(2.1)
	eq(r.result(), {winner = 0})
	r = Rounds.new(0, 1, 30.0, 2.0, 3.0)
	r.tick(3.1)
	r.add(0, 4)
	r.add(1, 4)
	r.finish()
	r.tick(2.1)
	eq(r.result(), {winner = -1}, "stejně bodů je remíza")


# --- Aréna ---

func test_arena_does_not_depend_on_frame_rate() -> void:
	var ends: Array = []
	for fps in [30, 60, 144]:
		var a := Arena.rect(Vector2(20, 20))
		var b := a.add(Vector2(-4, 0), 0.5)
		a.add(Vector2(0, 0.2), 0.5)
		b.push = Vector2(20, 0)
		for i in fps * 2:
			a.tick(1.0 / fps)
		ends.append(b.pos)
	ok(ends[0].distance_to(ends[1]) < 0.15 and ends[2].distance_to(ends[1]) < 0.15, str(ends))


func test_arena_collision_moves_both() -> void:
	var a := Arena.rect(Vector2(20, 20))
	var x := a.add(Vector2(-1, 0), 0.5)
	var y := a.add(Vector2(1, 0), 0.5)
	x.vel = Vector2(8, 0)
	var hits: Array = []
	for i in 60:
		hits.append_array(a.tick(1.0 / 60.0))
	eq(hits.size(), 1)
	eq([hits[0].a, hits[0].b], [x, y])
	ok(hits[0].power > 3.0)
	ok(y.pos.x > 1.2, "strčený odletěl")
	ok(x.pos.distance_to(y.pos) >= 0.99, "nejsou v sobě")
	eq(y.pos.y, 0.0)


func test_arena_heavy_body_wins_and_fixed_stands() -> void:
	var a := Arena.rect(Vector2(20, 20))
	var x := a.add(Vector2(-1, 0), 0.5)
	var post := a.add(Vector2(1, 0), 0.5)
	post.fixed = true
	x.vel = Vector2(8, 0)
	a.tick(1.0)
	eq(post.pos, Vector2(1, 0))
	ok(x.pos.x < 0.05, "odrazilo se to")


func test_arena_edges() -> void:
	var a := Arena.rect(Vector2(4, 4))
	a.solid = ["nahore"]
	var up := a.add(Vector2(0, 0), 0.5)
	up.vel = Vector2(0, -20)
	var side := a.add(Vector2(0, 1.2), 0.5)
	side.vel = Vector2(30, 0)
	var hits: Array = a.tick(1.0)
	ok(up.pos.y >= -1.5, "zeď drží")
	ok(hits.any(func(h: Dictionary) -> bool: return h.a == up and h.b == null))
	ok(not a.is_out(up))
	ok(a.is_out(side), "otevřenou stranou se vypadne")
	var ring := Arena.circle(3.0)
	var r := ring.add(Vector2.ZERO, 0.5)
	r.vel = Vector2(30, 30)
	ring.tick(1.0)
	ok(ring.is_out(r))
	ring = Arena.circle(3.0, true)
	r = ring.add(Vector2.ZERO, 0.5)
	r.vel = Vector2(30, 30)
	ring.tick(1.0)
	ok(r.pos.length() <= 2.501)


func test_arena_bodies_in_one_spot_separate() -> void:
	var a := Arena.rect(Vector2(9, 9))
	var x := a.add(Vector2.ZERO, 0.5)
	var y := a.add(Vector2.ZERO, 0.5)
	a.tick(0.2)
	ok(x.pos.is_finite() and y.pos.is_finite() and x.pos.distance_to(y.pos) > 0.9)


# --- Bezpečné čtení vstupů ---

func test_direction_from_phone() -> void:
	eq(Minigame.direction({x = 1.0, y = 0.0}), Vector2(1, 0))
	eq(Minigame.direction({x = 30.0, y = 40.0}), Vector2(0.6, 0.8), "nikdo neběží rychleji než naplno")
	eq(Minigame.direction({x = NAN, y = "a"}), Vector2.ZERO)
	eq(Minigame.direction({}), Vector2.ZERO)
