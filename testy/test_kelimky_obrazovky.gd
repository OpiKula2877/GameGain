extends TestCase
## Kelímky: stůl na PC a řada kelímků na telefonu.

const Logic := preload("res://minihry/kelimky/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var _sent: Array[Dictionary] = []


func _new(seed := 4) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _wait_for(phase: String, s: SceneScreen = null) -> void:
	for i in 60 * 30:
		if _pc().phase == phase:
			return
		g.tick(DT)
		if s:
			_show(s)
	ok(false, "nikdy: " + phase)


func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("kelimky")
	tree.root.add_child(s)
	s.show_view(_pc())
	return s


func _show(s: SceneScreen) -> void:
	s.show_view(_pc())
	s._process(DT)


# --- Scéna ---

func test_cups_never_pass_through_each_other() -> void:
	_new(11)
	var s := _scene()
	var closest := INF
	while _pc().phase != "konec":
		if _pc().phase == "michani":
			var cups: Array = s.table.places()
			eq(cups.size(), _pc().order.size())
			for i in cups.size():
				for j in i:
					closest = minf(closest, cups[i].distance_to(cups[j]))
		g.tick(DT)
		_show(s)
	ok(closest > KelimkyTable.WIDE, "nejblíž k sobě byly %.2f, kelímek má %.2f" % [closest, KelimkyTable.WIDE])
	s.free()


func test_cups_move_smoothly_through_the_whole_shuffle() -> void:
	_new(5)
	var s := _scene()
	_wait_for("michani", s)
	var before: Array = s.table.places()
	while _pc().phase == "michani":
		g.tick(DT)
		_show(s)
		var now: Array = s.table.places()
		for i in now.size():
			ok(now[i].distance_to(before[i]) < 0.45, "skok o %.2f" % now[i].distance_to(before[i]))
		before = now
	s.free()


func test_new_round_does_not_look_like_another_shuffle() -> void:
	_new(5)
	var s := _scene()
	_wait_for("odhaleni", s)
	_wait_for("ukaz", s)
	_show(s)
	var places: Array = s.table.places()
	for i in places.size():
		ok(absf(places[i].x - KelimkyTable.slot(i, places.size()).x) < 0.01, "kelímek %d stojí na svém místě" % i)
	s.free()


func test_ball_is_visible_only_in_the_show_and_the_reveal() -> void:
	_new()
	var s := _scene()
	var seen := {}
	while _pc().phase != "konec":
		g.tick(DT)
		_show(s)
		var phase: String = _pc().phase
		if s.table.ball_visible():
			seen[phase] = true
	eq(seen.keys(), ["ukaz", "odhaleni", "konec"])
	s.free()


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	for phase in ["michani", "volba", "odhaleni"]:
		_new()
		var whole := _scene()
		_wait_for(phase, whole)
		for i in 40:
			g.tick(DT)
			_show(whole)
		var late := _scene()
		var a: Array = whole.table.places()
		var b: Array = late.table.places()
		a.sort()
		b.sort()
		for i in a.size():
			ok(a[i].distance_to(b[i]) < 0.02, "%s: %s a %s" % [phase, a[i], b[i]])
		eq(late.table.ball_visible(), phase == "odhaleni")
		if phase == "odhaleni":
			eq(late.table.lifted(), _pc().right)
			for p in 2:
				eq(late.hand_at(p), _pc().guesses[p])
		whole.free()
		late.free()


func test_scene_does_not_give_away_a_guess() -> void:
	_new()
	var s := _scene()
	_wait_for("volba", s)
	g.handle_input(0, {at = 1, ms = 1})
	for i in 30:
		g.tick(DT)
		_show(s)
	eq([s.hand_at(0), s.hand_at(1)], [-1, -1])
	s.free()


# --- Telefon ---

func _phone(view: Dictionary) -> PhoneGame:
	_sent.clear()
	var frame := Control.new()
	frame.size = Vector2(405, 720)
	tree.root.add_child(frame)
	var p: PhoneGame = MinigameRegistry.phone_screen("kelimky")
	p.input.connect(func(data: Dictionary) -> void: _sent.append(data))
	frame.add_child(Ui.fill(p))
	p.show_view(view)
	return p


func _view(more := {}) -> Dictionary:
	return {me = 0, phase = "volba", left = 3.0, total = 3.5, round = 1, count = 3, scores = [1, 2], answered = [false, false]}.merged(more, true)


func test_phone_measures_the_tap_and_sends_it_once() -> void:
	var p := _phone(_view({phase = "michani"}))
	await tree.process_frame
	await tree.process_frame
	p._row._began(p._row.middle_of(1))
	eq(_sent, [], "při míchání se nedá tipovat")
	p.show_view(_view())
	await tree.process_frame
	await tree.process_frame
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() < from + 150:
		await tree.process_frame
	p.show_view(_view({left = 2.8}))
	p._row._began(p._row.middle_of(2))
	p._row._began(p._row.middle_of(0))
	eq(_sent.size(), 1, "volba je konečná")
	eq(_sent[0].at, 2)
	ok(absi(_sent[0].ms - (Time.get_ticks_msec() - from)) < 60, "naměřeno %s" % [_sent[0]])
	p.get_parent().free()


func test_every_place_is_under_the_finger() -> void:
	for count in [3, 4]:
		var p := _phone(_view({count = count}))
		await tree.process_frame
		await tree.process_frame
		for i: int in count:
			eq(p._row.place_at(p._row.middle_of(i)), i)
			eq(p._row.place_at(Vector2(p._row.middle_of(i).x, 4.0)), i, "stačí trefit sloupec")
		p.get_parent().free()


func test_phone_rebuilt_after_the_guess_stays_locked() -> void:
	var p := _phone(_view({mine = 0, answered = [true, false]}))
	await tree.process_frame
	await tree.process_frame
	p._row._began(p._row.middle_of(2))
	eq(_sent, [])
	eq(p._row.picked, 0)
	p.show_view(_view({round = 2, phase = "volba"}))
	eq(p._row.picked, -1, "nové kolo volbu smaže")
	p.get_parent().free()


func test_lost_tap_can_be_repeated() -> void:
	var p := _phone(_view())
	await tree.process_frame
	await tree.process_frame
	p._row._began(p._row.middle_of(2))
	# Pohled odeslaný ještě před klepnutím volbu nezruší, delší mlčení už ano.
	p.show_view(_view({left = 2.9}))
	eq(p._row.picked, 2)
	p.show_view(_view({left = 2.0}))
	eq(p._row.picked, -1)
	p.get_parent().free()


func test_phone_waits_with_the_result_for_the_pc() -> void:
	var v := _view({phase = "odhaleni", left = Logic.REVEAL_SECONDS, total = Logic.REVEAL_SECONDS, mine = 1, right = 1, guesses = [1, 0], times = [0.6, 0.7], gain = [1, 0]})
	var p := _phone(v)
	eq(p._row.right, -1)
	eq(p._score._scores[0], 0, "ani body nic neprozradí")
	p.show_view(v.merged({left = 1.0}, true))
	eq(p._row.right, 1)
	eq(p._score._scores[0], 1)
	p.get_parent().free()
