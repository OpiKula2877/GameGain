extends TestCase
## Políčko Aktivita: krátká hra jen pro toho, kdo na něj stoupl.

var game: FakeMinigame
var opened: Array[String] = []


func _flow(activities: Array[String] = ["automat", "kos", "zvonky"]) -> GameFlow:
	var s := GameState.create({}, 5)
	for i in range(1, s.board.top()):
		s.board.fields[i] = "klid"
	for i in [2, 4, 5, 6, 7]:
		s.board.fields[i] = "aktivita"
	s.board.stands.clear()
	for i in 2:
		s.players[i].pawn = ["bob", "kapr"][i]
		s.players[i].name = ["Bob", "Karel"][i]
		s.players[i].money = 0
	s.round = 1
	opened.clear()
	var make := func(id: String) -> Minigame:
		opened.append(id)
		game = FakeMinigame.new()
		game.kind = "solo"
		return game
	return GameFlow.new(s, make, [] as Array[String], activities)


func _step_on(f: GameFlow) -> Array[Dictionary]:
	f.debug_rolls = [2] as Array[int]
	return f.act(f.state.current, {a = "hod", step = f.step})


func test_only_the_one_who_stepped_plays() -> void:
	var f := _flow()
	var events := _step_on(f)
	eq(events[-1].e, "aktivita")
	eq(f.view_for(0).screen, "pravidla")
	eq(f.view_for(0).kind, "solo")
	eq(f.view_for(1).screen, "cekej")
	eq(f.waiting_names(), ["Bob"])
	eq(f.act(1, {a = "pripraven", step = f.step}).size(), 0)
	f.act(0, {a = "pripraven", step = f.step})
	eq(f.phase, "minihra")
	eq(game.active_player, 0)
	eq(f.view_for(0).screen, "minihra")
	eq(f.view_for(1).screen, "cekej", "soupeř se dívá na PC")
	eq(f.act(1, {a = "vstup", data = {points = 3}, step = f.step}).size(), 0, "a nemůže do toho sahat")


func test_reward_by_points_and_turn_goes_on() -> void:
	for c in [[0, 0], [1, 2], [2, 4], [3, 6], [99, 6], [-5, 0]]:
		var f := _flow()
		_step_on(f)
		f.act(0, {a = "pripraven", step = f.step})
		var events := f.act(0, {a = "vstup", data = {points = c[0]}, step = f.step})
		eq(events[-1].e, "aktivita_konec")
		eq(events[-1].amount, c[1], str(c))
		eq([f.state.players[0].money, f.state.players[1].money], [c[1], 0])
		eq(f.state.players[0].wins, 0, "do vyhraných miniher se nepočítá")
		eq([f.phase, f.state.current], ["hod", 1], "na řadě je druhý")


func test_activities_do_not_repeat() -> void:
	var f := _flow()
	for i in 3:
		f._land_on_activity()
		f.act(f.state.current, {a = "pripraven", step = f.step})
		f.act(f.state.current, {a = "vstup", data = {points = 1}, step = f.step})
	opened.sort()
	eq(opened, ["automat", "kos", "zvonky"] as Array[String])


func test_map_without_activities_pays_instead() -> void:
	var f := _flow([] as Array[String])
	var events := _step_on(f)
	eq(events[-1].e, "pole")
	eq(f.state.players[0].money, 3)
	eq(f.phase, "hod")


func test_used_activities_survive_saving() -> void:
	var s := GameState.create({}, 1)
	s.used_activities.append("kos")
	eq(GameState.from_dict(s.to_dict()).used_activities, ["kos"] as Array[String])
	var old := s.to_dict()
	old.erase("used_activities")
	eq(GameState.from_dict(old).used_activities, [] as Array[String], "starší uložená partie")


func test_registry_sorts_games_by_map() -> void:
	var infos := {serif = {kind = "duel"}, sekacky = {kind = "duel", maps = ["kopec"]},
			automat = {kind = "solo", maps = ["sidliste"]}, kos = {kind = "solo", maps = ["sidliste", "kopec"]}}
	eq(MinigameRegistry.pick(infos, "kopec", false), ["serif", "sekacky"] as Array[String])
	eq(MinigameRegistry.pick(infos, "sidliste", false), ["serif"] as Array[String])
	eq(MinigameRegistry.pick(infos, "sidliste", true), ["automat", "kos"] as Array[String])
	eq(MinigameRegistry.pick(infos, "valhala", true), [] as Array[String])
	for map in ["kopec", "sidliste", "valhala"]:
		ok(MinigameRegistry.pool(map).has("serif"), "Šerif je všude")
