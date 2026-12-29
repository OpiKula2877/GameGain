extends TestCase
## Hra pro jednoho: bot sedí na druhém místě a odehraje všechno, co by dělal člověk.


# --- Sedadlo ---

func test_bot_takes_the_free_seat() -> void:
	var s := Seats.new()
	s.claim("telefon", 10)
	eq(s.bot_seat(), -1)
	s.seat_bot()
	eq(s.bot_seat(), 1)
	eq(s.all_connected(), true)
	eq(s.tokens(), ["telefon", Seats.BOT] as Array[String])
	s.seat_bot()
	eq(s.tokens(), ["telefon", Seats.BOT] as Array[String], "druhý bot si nesedne")


func test_second_phone_replaces_the_bot_only_before_the_game() -> void:
	var s := Seats.new()
	s.claim("telefon", 10)
	s.seat_bot()
	s.bot_yields = false
	eq(s.claim("druhy", 11), -1, "uprostřed partie botovi místo nikdo nevezme")
	s.bot_yields = true
	eq(s.claim("druhy", 11), 1)
	eq(s.bot_seat(), -1)
	eq(s.all_connected(), true)


func test_phone_cannot_pretend_to_be_the_bot() -> void:
	var s := Seats.new()
	s.claim("telefon", 10)
	s.seat_bot()
	eq(s.claim(Seats.BOT, 66), -1)
	eq(s.owns(1, Seats.BOT), false)
	eq(s.bot_seat(), 1)


func test_bot_leaves_with_the_last_phone() -> void:
	var s := Seats.new()
	s.claim("telefon", 10)
	s.seat_bot()
	s.release(10)
	s.forget_disconnected()
	eq(s.bot_seat(), -1)
	eq(s.tokens(), ["", ""] as Array[String])


func test_bot_keeps_its_seat_after_resume() -> void:
	var s := Seats.new()
	s.claim("telefon", 10)
	s.seat_bot()
	s.arrange([Seats.BOT, "telefon"])
	eq(s.bot_seat(), 0)
	eq(s.player_of(10), 1)


# --- Výběr her ---

func test_pool_for_bot_has_only_games_the_bot_can_play() -> void:
	for map in ["sidliste", "kopec", "valhala"]:
		var all := MinigameRegistry.pool(map)
		var solo := MinigameRegistry.pool(map, true)
		ok(solo.size() >= 1, map)
		for id in solo:
			ok(all.has(id) and MinigameBot.exists(id), id)
	ok(MinigameRegistry.pool("sidliste", true).has("serif"), "rozstřel se hraje i s botem")


## Bez bota smí být jen hry, ve kterých jeden druhému musí něco říct.
func test_every_game_without_talking_has_a_bot() -> void:
	for id in MinigameRegistry.ids():
		var talks: bool = MinigameRegistry.create(id).info().get("talk", false)
		eq(MinigameBot.exists(id), not talks, id)


# --- Celá partie ---

## Druhý hráč je pro zkoušku taky bot, jen potvrzuje i to, co bot nechává na člověku.
func _match(seed: int, map := "sidliste") -> GameFlow:
	var state := GameState.create({map = map, length = 30, bot = "stredni"}, seed)
	var flow := GameFlow.new(state, MinigameRegistry.create, MinigameRegistry.pool(map, true), MinigameRegistry.activities(map))
	var bots := [BotPlayer.new(0, 0.6, seed), BotPlayer.new(1, 0.6, seed + 1)]
	flow.act(0, {a = "figurka", id = "pepa", step = flow.step})
	var time := 0.0
	while flow.phase != "statistiky" and time < 6000.0:
		for p in 2:
			for action: Dictionary in bots[p].think(flow, 0.05):
				flow.act(p, action)
		if flow.phase == "finale":
			flow.act(0, {a = "dalsi", step = flow.step})
		flow.tick(0.05)
		time += 0.05
	return flow


func test_bot_plays_the_whole_match() -> void:
	var flow := _match(3)
	eq(flow.phase, "statistiky")
	ok(flow.state.players[1].pawn not in ["", "pepa"], "vybral si jinou figurku")


func test_bot_plays_the_race_to_valhalla() -> void:
	eq(_match(4, "valhala").phase, "statistiky")


func _flow(phase := "") -> GameFlow:
	var state := GameState.create({}, 1)
	var flow := GameFlow.new(state, MinigameRegistry.create, ["serif"] as Array[String])
	if phase != "":
		for p in 2:
			state.players[p].pawn = ["pepa", "bob"][p]
		state.round = 1
		flow.phase = phase
	return flow


func _think(bot: BotPlayer, flow: GameFlow, seconds: float) -> Array:
	var out := []
	for i in roundi(seconds / 0.05):
		out.append_array(bot.think(flow, 0.05))
	return out


func test_bot_lets_the_human_choose_first() -> void:
	var flow := _flow()
	var bot := BotPlayer.new(1, 0.6, 1)
	eq(_think(bot, flow, 10.0), [])
	flow.act(0, {a = "figurka", id = "pepa", step = flow.step})
	var out := _think(bot, flow, 0.3)
	eq(out.size() > 0 and out[0].a == "figurka" and out[0].id != "pepa", true)


func test_bot_does_not_rush_and_does_not_move_out_of_turn() -> void:
	var flow := _flow("hod")
	var bot := BotPlayer.new(1, 0.6, 1)
	eq(_think(bot, flow, 5.0), [], "na tahu je člověk")
	flow.state.current = 1
	flow.step += 1
	eq(_think(bot, flow, 0.5), [], "chvilku počká, ať je vidět, kdo hraje")
	eq(_think(bot, flow, 2.0)[0].a, "hod")


func test_bot_waits_during_pause_and_never_confirms_the_finale() -> void:
	var flow := _flow("hod")
	flow.state.current = 1
	flow.paused = true
	var bot := BotPlayer.new(1, 0.6, 1)
	eq(_think(bot, flow, 5.0), [])
	flow = _flow("finale")
	flow.finale = {winner = 0}
	eq(_think(BotPlayer.new(1, 0.6, 1), flow, 20.0), [], "výsledek si má přečíst člověk")


func test_bot_buys_only_when_it_can_afford_it() -> void:
	for rich in [true, false]:
		var flow := _flow("stanek")
		flow.state.current = 1
		flow._stand = 0
		flow.state.players[1].money = 99 if rich else 0
		eq(_think(BotPlayer.new(1, 0.6, 1), flow, 3.0)[0].ano, rich)


func test_skill_follows_the_settings() -> void:
	ok(BotPlayer.skill_of("lehky") < BotPlayer.skill_of("stredni"))
	ok(BotPlayer.skill_of("stredni") < BotPlayer.skill_of("tezky"))
	eq(BotPlayer.skill_of("nesmysl"), BotPlayer.skill_of("stredni"))


# --- Obrazovky ---

func test_button_is_offered_only_to_a_lonely_player() -> void:
	var s := ConnectScreen.new()
	tree.root.add_child(s)
	for seats: Array in [[false, false], [true, false], [false, true], [true, true]]:
		s.set_seats(seats)
		eq(s.bot_button.visible, seats[0] != seats[1], str(seats))
	var asked := [0]
	s.bot_wanted.connect(func() -> void: asked[0] += 1)
	s.bot_button.pressed.emit()
	eq(asked[0], 1)
	s.free()


func test_difficulty_is_in_settings_only_with_the_bot() -> void:
	for with_bot in [true, false]:
		var s := SettingsScreen.new(false, SettingsScreen.MAPS, with_bot)
		tree.root.add_child(s)
		var hard := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Těžký")
		eq(hard.size(), 1 if with_bot else 0)
		var out := []
		s.start.connect(func(settings: Dictionary) -> void: out.append(settings))
		s.begin()
		eq(out[0].bot, "stredni")
		if with_bot:
			hard[0].button_pressed = true
			s.begin()
			eq(out[1].bot, "tezky")
		s.free()


func test_phone_gets_a_tip_how_to_agree_with_the_bot() -> void:
	var flow := _flow("hod")
	flow._ids = ["garaze"]
	flow.stake = "vsechno"
	flow._open_minigame("garaze")
	eq(flow.view_for(0).tip, "", "proti člověku se neradí")
	flow.state.tokens = ["telefon", Seats.BOT]
	ok(flow.view_for(0).tip != "")


func test_every_shared_choice_has_a_tip() -> void:
	for id in MinigameRegistry.ids():
		var info := MinigameRegistry.create(id).info()
		if info.kind == "coop" and "vyber" in info.controls and MinigameBot.exists(id):
			ok(MinigameBot.of(id, 0, 0.6, 1).tip() != "", id)


## V kooperaci je i lehký bot použitelný parťák.
func test_easy_bot_is_still_a_decent_partner() -> void:
	ok(BotPlayer.skill_for("coop", 0.3) >= 0.6)
	eq(BotPlayer.skill_for("duel", 0.3), 0.3)
	ok(BotPlayer.skill_for("coop", 0.9) <= 1.0)
