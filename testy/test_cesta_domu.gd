extends TestCase

const Logic := preload("res://minihry/cesta_domu/logic.gd")
const ROUND_OVER := Logic.SHOW_SECONDS + 0.1

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


## Místa dvora na mapě hráče v rozsahu 0 až 1, jak je vidí prst.
static func _paper(places: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in places:
		out.append(p / CestaYard.HALF / 2.0 + Vector2.ONE / 2.0)
	return out


## Nakreslí hráči čáru přes daná místa jeho mapy, po zprávách jako telefon.
func _draw(player: int, places: Array, start := true) -> void:
	for i in places.size():
		g.tick(0.06)
		g.handle_input(player, {draw = _paper([places[i]]), start = start and i == 0, live = true})


func _stop(player: int, index: int) -> Vector2:
	return g.view_for(player).stops[index].at


func _home(player: int, a: int, b: int) -> void:
	_draw(player, [CestaYard.PUB, _stop(player, a), _stop(player, b), CestaYard.DOOR])
	ok(g.view_for(player).answered[player], "hráč %d došel" % player)


## Dvě cesty, každá po jiné straně dvora.
func _apart() -> Array:
	var same := signf(_stop(0, 0).x) == signf(_stop(0, 2).x)
	return [[0, 2], [1, 3]] if same else [[0, 3], [1, 2]]


func test_same_way_is_all_common() -> void:
	_new()
	_home(0, 1, 3)
	eq(_pc().phase, "kresli")
	_home(1, 1, 3)
	eq(_pc().phase, "odhaleni", "oba doma, na čas se nečeká")
	ok(_pc().shares[0] > 0.97, "společné %.2f" % _pc().shares[0])


func test_different_ways_do_not() -> void:
	_new()
	var sides := _apart()
	_home(0, sides[0][0], sides[0][1])
	_home(1, sides[1][0], sides[1][1])
	ok(_pc().shares[0] < 0.3, "společné %.2f" % _pc().shares[0])


## Půlka cesty společně není ani výhra, ani prohra: počítá se průměr za celou hru.
func test_half_of_the_way_counts_as_half() -> void:
	for seed in 60:
		_new(seed)
		_home(0, 0, 2)
		_home(1, 0, 3)
		ok(_pc().shares[0] > 0.2 and _pc().shares[0] < 0.6, "seed %d: společné %.2f" % [seed, _pc().shares[0]])


func test_two_perfect_evenings_are_enough() -> void:
	_new()
	for i in 2:
		eq(g.result(), {})
		_home(0, 0, 3)
		_home(1, 0, 3)
		g.tick(ROUND_OVER)
	eq(g.result(), {success = true})


func test_two_lost_evenings_end_it() -> void:
	_new()
	for i in 2:
		eq(g.result(), {})
		var sides := _apart()
		_home(0, sides[0][0], sides[0][1])
		_home(1, sides[1][0], sides[1][1])
		g.tick(ROUND_OVER)
	eq(g.result(), {success = false})


func test_ends_without_a_touch() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		g.tick(0.1)
		time += 0.1
	eq(g.result(), {success = false})
	ok(time <= 60.0, "trvalo %.0f s" % time)
	ok(Logic.ROUNDS * (Logic.SECONDS + Logic.SHOW_SECONDS) <= 60.0, "nejdelší hra")


# --- Kreslení ---

func test_way_needs_a_stop_in_both_halves() -> void:
	_new()
	_draw(0, [CestaYard.PUB, _stop(0, 1), CestaYard.DOOR])
	ok(not _pc().answered[0], "s jednou zastávkou se domů nesmí")
	_new()
	_draw(0, [CestaYard.PUB, _stop(0, 1), _stop(0, 3), CestaYard.DOOR])
	ok(_pc().answered[0])


func test_way_starts_at_the_pub() -> void:
	_new()
	_draw(0, [Vector2(0, 0), _stop(0, 1), _stop(0, 2)])
	eq(g.view_for(0).route.size(), 0)


func test_lifted_finger_goes_on_and_touch_rubs_out() -> void:
	_new()
	_draw(0, [CestaYard.PUB, _stop(0, 1)])
	var line: PackedVector2Array = g.view_for(0).route
	_draw(0, [_stop(0, 1) + Vector2(0.4, 0.2), _stop(0, 2)])
	ok(g.view_for(0).route.size() > line.size(), "pokračuje od konce")
	eq(g.view_for(0).route.slice(0, line.size()), line)
	_draw(0, [line[4]])
	eq(g.view_for(0).route, line.slice(0, 5), "dotyk na čáře umaže zbytek")
	_draw(0, [CestaYard.PUB])
	eq(g.view_for(0).route.size(), 1, "od hospody se začíná znovu")


func test_way_walks_around_obstacles() -> void:
	for seed in 40:
		_new(seed)
		for b: Dictionary in g.view_for(0).blocks:
			_draw(0, [CestaYard.PUB, b.at + (b.at - CestaYard.PUB).normalized() * 2.0])
			for i in range(1, g.view_for(0).route.size()):
				var line: PackedVector2Array = g.view_for(0).route
				for other: Dictionary in g.view_for(0).blocks:
					ok(Geometry2D.get_closest_point_to_segment(other.at, line[i - 1], line[i]).distance_to(other.at) > CestaYard.RADIUS - 0.05,
							"seed %d: trasa vede skrz překážku" % seed)


func test_fast_finger_and_slow_finger_draw_the_same() -> void:
	_new()
	var a := CestaRoute.new(PackedVector2Array(), PackedVector2Array())
	var b := CestaRoute.new(PackedVector2Array(), PackedVector2Array())
	a.stroke(PackedVector2Array([CestaYard.PUB, Vector2(2, 0)]), true)
	b.stroke(PackedVector2Array([CestaYard.PUB]), true)
	for i in range(1, 60):
		b.stroke(PackedVector2Array([CestaYard.PUB.lerp(Vector2(2, 0), i / 59.0)]), false)
	ok(a.points[-1].distance_to(b.points[-1]) < 0.35)
	eq(CestaRoute.part(a.points, CestaRoute.common(a.points, b.points, 0.1)), 1.0)


func test_meeting_head_on_is_not_walking_together() -> void:
	var there := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(2, 0)])
	var back := PackedVector2Array([Vector2(2, 0.1), Vector2(1, 0.1), Vector2(0, 0.1)])
	eq(CestaRoute.part(there, CestaRoute.common(there, there, 0.5)), 1.0)
	eq(CestaRoute.part(there, CestaRoute.common(there, back, 0.5)), 0.0)


func test_legs_do_not_last_for_scribbling() -> void:
	_new()
	var places := [CestaYard.PUB]
	for i in 30:
		places.append(Vector2(4.5 if i % 2 == 0 else -4.5, 5.0 - i * 0.3))
	_draw(0, places)
	var line: PackedVector2Array = g.view_for(0).route
	ok(line.size() < 90 and _length(line) <= CestaYard.longest(g._yard.stops), "délka %.1f" % _length(line))
	ok(not _pc().answered[0])


func _length(line: PackedVector2Array) -> float:
	var out := 0.0
	for i in range(1, line.size()):
		out += line[i].distance_to(line[i - 1])
	return out


func test_every_honest_way_is_walkable() -> void:
	for seed in 60:
		for pair: Array in [[0, 2], [0, 3], [1, 2], [1, 3]]:
			_new(seed)
			_home(0, pair[0], pair[1])


func test_unfinished_way_when_time_runs_out() -> void:
	_new()
	_draw(0, [CestaYard.PUB, _stop(0, 1), _stop(0, 3)])
	_draw(1, [CestaYard.PUB, _stop(1, 1)])
	g.tick(Logic.SECONDS)
	eq(_pc().phase, "odhaleni")
	eq(_pc().answered, [true, false], "dvě zastávky stačí, domů se dojde po slepu. S jednou se usne")
	eq(_pc().routes[0][-1], CestaYard.DOOR)
	eq(_pc().shares, [0.0], "kdo spí venku, nejde s nikým")


func test_nobody_draws_anything() -> void:
	_new()
	g.tick(Logic.SECONDS + 0.1)
	eq([_pc().shares, _pc().routes[0].size()], [[0.0], 0])


# --- Vstup z cizího zařízení ---

func test_nonsense_draws_nothing() -> void:
	_new()
	var many := PackedVector2Array()
	many.resize(Logic.MOST_POINTS + 1)
	many.fill(_paper([CestaYard.PUB])[0])
	var pub := _paper([CestaYard.PUB])[0]
	for draw: Variant in [null, 3, "L", [], [[0.5, 0.9]], [pub], PackedVector2Array(), many, PackedVector2Array([pub, Vector2(NAN, 0.5)]),
			PackedVector2Array([Vector2(INF, 0)]), {a = 1}, true, PackedFloat32Array([0.5, 0.9])]:
		g.tick(0.05)
		g.handle_input(0, {draw = draw, start = true})
	eq(g.view_for(0).route.size(), 0)
	g.handle_input(0, {draw = PackedVector2Array([pub]), start = "ano"})
	eq(g.view_for(0).route.size(), 0, "začátek tahu je jen opravdové true")


func test_far_away_finger_stays_in_the_yard() -> void:
	_new()
	g.handle_input(0, {draw = PackedVector2Array([_paper([CestaYard.PUB])[0], Vector2(1e30, -1e30), Vector2(-5, 0.5)]), start = true})
	var line: PackedVector2Array = g.view_for(0).route
	ok(line.size() > 5)
	for p in line:
		ok(absf(p.x) <= CestaYard.HALF.x and absf(p.y) <= CestaYard.HALF.y)


func test_flood_of_messages_is_cut() -> void:
	_new()
	_draw(0, [CestaYard.PUB])
	var before: int = g.view_for(0).route.size()
	for i in 500:
		g.handle_input(0, {draw = _paper([Vector2(0, 6.0 - i * 0.02)]), start = false})
	ok(g.view_for(0).route.size() - before < 3, "bez uplynulého času projde jen pár zpráv")
	g.tick(0.5)
	g.handle_input(0, {draw = _paper([Vector2(0, 3.0)]), start = false})
	ok(g.view_for(0).route.size() - before > 5, "poctivý telefon to nezablokuje natrvalo")


func test_honest_phone_is_never_cut() -> void:
	_new()
	_draw(0, [CestaYard.PUB])
	for i in 200:
		g.tick(0.05)
		g.handle_input(0, {draw = _paper([Vector2(sin(i * 0.1) * 0.1, 5.8)]), start = false})
		ok(g._budget[0] >= 1.0)


# --- Tajemství a dohoda předem ---

func test_drawing_is_secret() -> void:
	_new()
	var phone := var_to_str(g.view_for(0))
	var pc := var_to_str(_pc())
	_draw(1, [CestaYard.PUB, _stop(1, 0), _stop(1, 3)])
	g._left = Logic.SECONDS
	eq(var_to_str(g.view_for(0)), phone, "rozdělaná trasa se neprozradí")
	eq(var_to_str(_pc()), pc)
	_draw(1, [CestaYard.DOOR], false)
	g._left = Logic.SECONDS
	for spec: Array in [[g.view_for(0), phone], [_pc(), pc]]:
		eq(spec[0].answered, [false, true])
		spec[0].answered = [false, false]
		eq(var_to_str(spec[0]), spec[1], "kromě toho, že druhý došel, se nic nezmění")


func test_tv_does_not_know_the_yard_before_the_reveal() -> void:
	_new()
	for key in ["stops", "blocks", "route", "routes", "common"]:
		ok(not _pc().has(key), key)
	ok(not g.view_for(0).has("routes") and not g.view_for(0).has("common"))
	g.tick(Logic.SECONDS + 0.1)
	eq(_pc().stops.size(), CestaYard.STOPS)
	g.tick(ROUND_OVER)
	ok(not _pc().has("stops"), "další dvůr je zase tajný")


## Kdyby byl zrcadlově vždycky právě jeden telefon, stačilo by „ty zleva, já zprava“.
func test_every_phone_flips_its_own_coin() -> void:
	var seen := {}
	for seed in 400:
		_new(seed)
		var key := ""
		g.tick(Logic.SECONDS + 0.1)
		for p in 2:
			var truth: Vector2 = _pc().stops[0].at
			var mirrored := _stop(p, 0).x != truth.x
			key += str(int(mirrored))
			for i in CestaYard.STOPS:
				truth = _pc().stops[i].at
				eq(_stop(p, i), Vector2(-truth.x if mirrored else truth.x, truth.y))
		seen[key] = seen.get(key, 0) + 1
	eq(seen.size(), 4)
	for key: String in seen:
		ok(seen[key] > 70 and seen[key] < 130, "zrcadla %s: %d ze 400" % [key, seen[key]])


func test_both_sides_of_the_yard_are_the_same() -> void:
	for seed in 200:
		_new(seed)
		var s: PackedVector2Array = g._yard.stops
		for i in [0, 2]:
			ok(Vector2(-s[i].x, s[i].y).distance_to(s[i + 1]) < CestaYard.WOBBLE * 3.0)
			eq([CestaYard.far(s[i]), CestaYard.far(s[i + 1])], [i == 2, i == 2])
		for b: Vector2 in g._yard.blocks:
			ok(absf(b.x) <= CestaYard.WOBBLE, "překážka na jedné straně by poradila, kudy")


func test_yard_changes_every_round() -> void:
	_new()
	var before: Array = g.view_for(0).stops
	g.tick(Logic.SECONDS + 0.1)
	g.tick(ROUND_OVER)
	var after: Array = g.view_for(0).stops
	ok(before != after)
	for s: Dictionary in after:
		ok(before.all(func(o: Dictionary) -> bool: return o.id != s.id), "stejná zastávka podruhé: %s" % s.id)


func test_yard_leaves_room_for_the_finger() -> void:
	for seed in 200:
		_new(seed)
		var v := g.view_for(0)
		eq([v.stops.size(), v.blocks.size()], [CestaYard.STOPS, CestaYard.BLOCKS], "seed %d" % seed)
		for i in v.stops.size():
			for k in i:
				ok(v.stops[i].at.distance_to(v.stops[k].at) > 2.5)
			for b: Dictionary in v.blocks:
				ok(v.stops[i].at.distance_to(b.at) > CestaYard.RADIUS + CestaRoute.VISIT)


# --- Obtížnost ---

## Ruka není pravítko: čára se vlní a místa se trefují přibližně.
func _sketch(places: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var phase := rng.randf() * TAU
	for i in range(1, places.size()):
		var bend := rng.randf_range(-0.5, 0.5)
		var way: Vector2 = places[i] - places[i - 1]
		for k in 10:
			var t := k / 10.0
			out.append(places[i - 1] + way * t + way.orthogonal().normalized() * (bend * sin(t * PI) + 0.12 * sin(phase + (i + t) * 5.0)))
	out.append(places[-1])
	return out


## Zahraje celou hru. choose(hráč, zastávky na jeho mapě) vrátí místa, přes která jde mezi hospodou a vchodem.
func _success_rate(games: int, choose: Callable) -> Dictionary:
	var won := 0
	var rounds := 0
	var good := 0.0
	for seed in games:
		_new(seed)
		while g.result().is_empty():
			for p in 2:
				var stops := PackedVector2Array(g.view_for(p).stops.map(func(s: Dictionary) -> Vector2: return s.at))
				var hand := _paper(Array(_sketch([CestaYard.PUB] + choose.call(p, stops) + [CestaYard.DOOR])))
				for i in range(0, hand.size(), 16):
					g.handle_input(p, {draw = hand.slice(i, i + 16), start = i == 0})
			if _pc().phase == "kresli":
				g.tick(Logic.SECONDS)
			rounds += 1
			good += _pc().shares[-1]
			g.tick(ROUND_OVER)
		won += int(g.result().success)
	return {game = won / float(games), round = good / float(rounds)}


## Z každé dvojice vybere s danou šancí tu nápadnější zastávku, jinak kteroukoli.
func _taste(taste: float) -> Callable:
	return func(_p: int, stops: PackedVector2Array) -> Array:
		return [0, 2].map(func(i: int) -> Vector2: return stops[i if rng.randf() < taste else i + rng.randi() % 2])


func test_decent_pair_succeeds_about_every_other_time() -> void:
	var blind := _success_rate(400, _taste(0.0))
	var decent := _success_rate(400, _taste(0.55))
	var great := _success_rate(200, _taste(0.7))
	print("     cesta domů: naslepo %.0f %% (společné %.0f %%), slušná dvojice %.0f %% (společné %.0f %%), sehraná %.0f %%" % [blind.game * 100, blind.round * 100,
			decent.game * 100, decent.round * 100, great.game * 100])
	ok(blind.game < 0.33, "naslepo %.2f" % blind.game)
	ok(decent.game >= 0.5 and decent.game <= 0.65, "slušná dvojice %.2f" % decent.game)


## Zastávka z půlky, která vyjde podle pravidla nejmenší.
static func _least(stops: PackedVector2Array, first: int, value: Callable) -> Vector2:
	return stops[first] if value.call(stops[first]) < value.call(stops[first + 1]) else stops[first + 1]


## Domluvy, které jdou uzavřít ještě před hrou. Odhad vzdálenosti od oka se plete o pár procent.
func test_no_agreement_beats_playing_together() -> void:
	var eye := func() -> float: return rng.randfn(1.0, 0.05)
	var left := func(s: Vector2) -> float: return s.x
	var right := func(s: Vector2) -> float: return -s.x
	var pub := func(s: Vector2) -> float: return s.distance_to(CestaYard.PUB) * eye.call()
	var door := func(s: Vector2) -> float: return s.distance_to(CestaYard.DOOR) * eye.call()
	var both := func(low: Callable, high: Callable) -> Callable:
		return func(_p: int, stops: PackedVector2Array) -> Array: return [_least(stops, 0, low), _least(stops, 2, high)]
	var shortest := func(_p: int, stops: PackedVector2Array) -> Array:
		var best := []
		var least := INF
		for a in 2:
			for b in 2:
				var way: float = CestaYard.way(stops[a], stops[2 + b]) * eye.call()
				if way < least:
					least = way
					best = [stops[a], stops[2 + b]]
		return best
	# Držet se osy dvora a k zastávkám jen odskočit.
	var axis := func(_p: int, stops: PackedVector2Array) -> Array:
		var a := _least(stops, 0, left)
		var b := _least(stops, 2, left)
		return [Vector2(0, a.y), a * Vector2(0.72, 1), Vector2(0, a.y), Vector2(0, b.y), b * Vector2(0.72, 1), Vector2(0, b.y)]
	# Obejít v první nebo druhé půlce obě strany, aby bylo společné aspoň něco.
	var loop := func(_p: int, stops: PackedVector2Array) -> Array: return [_least(stops, 0, left), CestaYard.PUB + Vector2(0, -1.3), _least(stops, 0, right), _least(stops, 2, left)]
	var around := func(_p: int, stops: PackedVector2Array) -> Array:
		return [_least(stops, 0, left), _least(stops, 2, left), CestaYard.DOOR + Vector2(0, 1.6), _least(stops, 2, right)]
	var zigzag := func(_p: int, stops: PackedVector2Array) -> Array: return [_least(stops, 0, left), Vector2(0, 1.55), _least(stops, 0, right), _least(stops, 2, right)]
	var zigzag_far := func(_p: int, stops: PackedVector2Array) -> Array: return [_least(stops, 0, left), _least(stops, 2, left), Vector2(0, -1.55), _least(stops, 2, right)]
	var middle := func(_p: int, stops: PackedVector2Array) -> Array:
		return [_least(stops, 0, left), Vector2(0, 1.55), Vector2(0, -1.55), _least(stops, 2, left)]
	for spec: Array in [["oba zleva", both.call(left, left)], ["esíčko", both.call(left, right)],
			["ty zleva, já zprava", func(p: int, stops: PackedVector2Array) -> Array: return both.call([left, right][p], [left, right][p]).call(p, stops)],
			["ty rovně, já esíčkem", func(p: int, stops: PackedVector2Array) -> Array: return both.call(left, [left, right][p]).call(p, stops)],
			["nejblíž hospodě", both.call(pub, pub)], ["nejblíž vchodu", both.call(door, door)], ["nejkratší", shortest],
			["po ose", axis], ["přes střed", middle], ["klikatě u hospody", zigzag], ["klikatě u vchodu", zigzag_far], ["obě u hospody", loop], ["obě u vchodu", around]]:
		var rate := _success_rate(120, spec[1])
		print("     dohoda „%s“: %.0f %% (společné %.0f %%)" % [spec[0], rate.game * 100, rate.round * 100])
		ok(rate.game < 0.6, "dohoda „%s“ vyhrává v %.0f %%" % [spec[0], rate.game * 100])


# --- Telefon ---

func _phone(player: int) -> PhoneGame:
	var screen: PhoneGame = MinigameRegistry.phone_screen("cesta_domu")
	screen.size = Vector2(365, 640)
	tree.root.add_child(screen)
	await tree.process_frame
	screen.show_view(g.view_for(player).merged({me = player}))
	await tree.process_frame
	await tree.process_frame
	return screen


func _map(screen: PhoneGame) -> CestaMap:
	return screen.find_children("*", "CestaMap", true, false)[0]


func _touch(map: CestaMap, place: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = map.get_global_transform() * map.at_paper(place)
	e.pressed = pressed
	map._input(e)


func _slide(map: CestaMap, place: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = map.get_global_transform() * map.at_paper(place)
	map._input(e)


func test_every_picture_is_ready() -> void:
	for id: String in Logic.PLACES + Logic.BLOCKS + ["bar", "vchod"] as Array[String]:
		var path := "res://ui/obrazky/vec_%s.webp" % id
		ok(ResourceLoader.exists(path), path)
		ok(FileAccess.get_file_as_bytes(path).size() < 15000, path)


## Prst na skle, zprávy do logiky a zpátky: obě strany musí mít stejnou čáru.
func test_finger_draws_the_same_way_on_the_phone_and_on_the_pc() -> void:
	for player in 2:
		_new(3)
		var s := await _phone(player)
		var map := _map(s)
		s.input.connect(func(data: Dictionary) -> void: g.handle_input(player, data))
		var places := [CestaYard.PUB, _stop(player, 1), _stop(player, 2), CestaYard.DOOR]
		_touch(map, places[0], true)
		for i in range(1, places.size()):
			for k in range(1, 13):
				_slide(map, places[i - 1].lerp(places[i], k / 12.0))
				map._process(0.05)
				g.tick(0.05)
		ok(_pc().answered[player], "hráč %d dokreslil domů" % player)
		ok(map.route.home, "telefon to ví hned, nečeká na síť")
		var ours := map.route.points
		var theirs: PackedVector2Array = g.view_for(player).route
		ok(CestaRoute.part(ours, CestaRoute.common(ours, theirs, 0.35)) > 0.99, "telefon a PC vidí stejnou čáru")
		s.queue_free()


func test_phone_sends_only_what_the_pc_accepts() -> void:
	_new()
	var s := await _phone(0)
	var sent := []
	s.input.connect(func(data: Dictionary) -> void: sent.append(data))
	var many := PackedVector2Array()
	for i in 1000:
		many.append(Vector2(0.5, 0.94 - i * 0.0005))
	s._send_stroke(many, true)
	ok(sent.size() <= 4, "%d zpráv" % sent.size())
	for i in sent.size():
		ok(sent[i].draw.size() <= Logic.MOST_POINTS)
		eq(sent[i].start, i == 0)
	eq(sent[-1].draw[-1], many[-1], "konec čáry se neztratí")
	s.queue_free()


func test_phone_built_again_keeps_the_half_drawn_way() -> void:
	_new()
	_draw(1, [CestaYard.PUB, _stop(1, 0)])
	var line: PackedVector2Array = g.view_for(1).route
	var s := await _phone(1)
	eq(_map(s).route.points, line)
	eq(_map(s).route.visited, [0] as Array[int])
	ok(_map(s).enabled)
	s.input.connect(func(data: Dictionary) -> void: g.handle_input(1, data))
	# Kreslí se dál od konce čáry, ne od hospody.
	_touch(_map(s), line[-1], true)
	for k in range(1, 9):
		_slide(_map(s), line[-1].lerp(_stop(1, 2), k / 8.0))
		_map(s)._process(0.05)
		g.tick(0.05)
	eq(g.view_for(1).route.slice(0, line.size()), line)
	ok(g.view_for(1).route.size() > line.size() + 3)
	s.queue_free()


func test_old_view_does_not_rub_out_a_fresh_line() -> void:
	_new()
	var s := await _phone(0)
	var map := _map(s)
	var old := g.view_for(0).merged({me = 0})
	_touch(map, CestaYard.PUB, true)
	for k in range(1, 9):
		_slide(map, CestaYard.PUB.lerp(_stop(0, 0), k / 8.0))
		map._process(0.05)
	_touch(map, _stop(0, 0), false)
	var size := map.route.points.size()
	ok(size > 5)
	s.show_view(old)
	eq(map.route.points.size(), size, "pohled z chvíle před tahem čáru nesmaže")
	map._process(CestaMap.SETTLE + 0.1)
	s.show_view(old)
	eq(map.route.points.size(), 0, "když ale PC o čáře neví ani potom, platí PC")
	s.queue_free()


func test_phone_does_not_spoil_the_reveal() -> void:
	_new()
	_home(0, 0, 2)
	_home(1, 0, 3)
	var s := await _phone(0)
	eq(_map(s).shown().size(), 1, "napřed dojdou figurky na PC")
	g.tick(Logic.ARRIVE + 0.1)
	s.show_view(g.view_for(0).merged({me = 0}))
	eq(_map(s).shown().size(), 2)
	g.tick(ROUND_OVER)
	s.show_view(g.view_for(0).merged({me = 0}))
	eq([_map(s).shown().size(), _map(s).route.points.size()], [0, 0], "nový večer, čistý plánek")
	s.queue_free()


# --- Scéna ---

func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("cesta_domu")
	tree.root.add_child(s)
	return s


func _run_scene(s: SceneScreen, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		g.tick(0.05)
		s.show_view(_pc())
		s._process(0.05)


func test_scene_built_during_the_reveal_shows_the_truth() -> void:
	_new()
	_home(0, 0, 2)
	_home(1, 0, 3)
	g.tick(Logic.ARRIVE + 1.0)
	var s := _scene()
	s.show_view(_pc())
	s._process(0.02)
	eq(s._ground.stops.size(), CestaYard.STOPS)
	for p in 2:
		ok(s.pawns[p].position.distance_to(s.AT_HOME[p]) < 0.1, "hráč %d je doma" % p)
		eq(s._trails[p]._points.size(), _pc().routes[p].size())
		ok(s._trails[p].lit_pieces() > 0, "společný kus svítí")
	var ids: Array = _pc().stops.map(func(t: Dictionary) -> String: return t.id)
	eq(s._ground.marks(), {ids[0]: CestaTrail.GOLD, ids[2]: Ui.PLAYER[0], ids[3]: Ui.PLAYER[1]})
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0, "staré odhalení nic nespustí")
	s.queue_free()


func test_scene_does_not_spoil_the_reveal() -> void:
	_new()
	var s := _scene()
	s.show_view(_pc())
	eq(s._ground.stops.size(), 0, "při kreslení je dvůr prázdný")
	_home(0, 0, 2)
	_home(1, 0, 2)
	_run_scene(s, 0.5)
	eq([s._ground.stops.size(), s._ground.marks().size()], [CestaYard.STOPS, 0])
	_run_scene(s, Logic.ARRIVE - 0.4)
	eq(s._ground.marks().size(), 2)
	_run_scene(s, Logic.SHOW_SECONDS)
	eq(s._ground.stops.size(), 0, "další večer je dvůr zase prázdný")
	s.queue_free()


## Nejhezčí chvíle hry: oba jdou celou cestu spolu. Musí být vidět oba, ne jeden v druhém.
func test_the_same_way_is_walked_side_by_side() -> void:
	_new()
	var s := _scene()
	s.show_view(_pc())
	_home(0, 0, 3)
	_home(1, 0, 3)
	_run_scene(s, s.START + 0.3)
	while g.view_for(0).left > Logic.SHOW_SECONDS - Logic.ARRIVE + 0.3:
		_run_scene(s, 0.05)
		var gap: float = s.pawns[0].position.distance_to(s.pawns[1].position)
		ok(gap > 0.55 and gap < 1.6, "mezera %.2f v čase %.1f" % [gap, s._time])
	s.queue_free()


func test_scene_survives_a_night_outside_and_an_empty_map() -> void:
	_new()
	var s := _scene()
	_draw(0, [CestaYard.PUB, _stop(0, 1)])
	g.tick(Logic.SECONDS)
	_run_scene(s, Logic.ARRIVE + 0.5)
	ok(s.pawns[0].position.distance_to(CestaGround.at(_pc().routes[0][-1])) < 0.6, "usne tam, kam došel")
	ok(s.pawns[1].position.distance_to(s.WAITING[1]) < 0.1, "kdo nic nenakreslil, zůstal u hospody")
	s.queue_free()


func test_everyone_ends_below_the_verdict() -> void:
	_new()
	var s := _scene()
	s.show_view(_pc())
	_home(0, 0, 2)
	_home(1, 1, 3)
	_run_scene(s, Logic.ARRIVE + 1.2)
	var screen := s.camera.get_viewport().get_visible_rect().size
	# Okno bez obrazu je čtvercové, hra běží na 16 : 9.
	var wide := screen.aspect() / (16.0 / 9.0)
	for p in s.pawns:
		var head := s.camera.unproject_position(p.global_position + Vector3(0, 1.8, 0)) / screen
		var feet := s.camera.unproject_position(p.global_position) / screen
		feet.x = 0.5 + (feet.x - 0.5) * wide
		ok(head.y > 0.385 and feet.y < 0.9 and feet.x > 0.05 and feet.x < 0.95, "hlava %.2f, nohy %s, okno %s" % [head.y, feet, screen])
	s.queue_free()
