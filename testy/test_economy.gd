extends TestCase


func _state() -> GameState:
	return GameState.create({length = 45}, 1)


func test_defaults() -> void:
	var s := GameState.create({}, 1)
	eq(s.settings, {length = 45, interval = 1, cap = 10, handicap = true, map = "sidliste", bot = "stredni"})
	eq(s.players.size(), 2)
	eq(s.players[0].money, 10)


func test_stand_prices() -> void:
	var s := _state()
	s.players[0].money = 50
	s.players[1].money = 15
	eq(Economy.stand_price(s, 0), 20)
	ok(Economy.buy(s, 0, 0), "první nákup")
	eq(s.players[0].money, 30)
	eq(s.players[0].clubs, 1)
	eq(s.players[0].spent, 20)
	ok(not Economy.can_buy(s, 0, 0), "jen jedna na hráče a stánek")
	eq(Economy.stand_price(s, 0), 15)
	ok(Economy.buy(s, 1, 0), "druhý nákup")
	eq(s.players[1].money, 0)
	eq(Economy.stand_price(s, 1), 20, "jiný stánek je nedotčený")


func test_cannot_afford() -> void:
	var s := _state()
	s.players[0].money = 19
	ok(not Economy.buy(s, 0, 0))
	eq(s.players[0].money, 19)
	eq(s.players[0].clubs, 0)


func test_no_negative_money() -> void:
	var p := PlayerState.new()
	p.money = 2
	eq(Economy.lose(p, 3), 2)
	eq(p.money, 0)
	eq(p.spent, 0, "pokuta není útrata")


func test_gain_counts_as_earned() -> void:
	var p := PlayerState.new()
	Economy.gain(p, 3)
	eq(p.money, 13)
	eq(p.earned, 3)
