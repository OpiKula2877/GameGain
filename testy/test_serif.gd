extends TestCase

const Logic := preload("res://minihry/serif/logic.gd")

var g: Minigame


func _new(data := {}, handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	g.setup({rng = rng, data = data, handicap = handicap})


## Posune čas k prvnímu povelu daného druhu. Vrátí jeho číslo, nebo 0.
func _until(real: bool) -> int:
	for i in 4000:
		var cue: Dictionary = g.view_for(0).cue
		if not cue.is_empty() and g.is_real(cue.id) == real:
			return cue.id
		g.tick(0.02)
	return 0


func _shoot(player: int, cue: int, ms: int) -> void:
	g.handle_input(player, {round = g.view_for(0).round, cue = cue, ms = ms})


func test_faster_wins() -> void:
	_new()
	var cue := _until(true)
	_shoot(0, cue, 310)
	_shoot(1, cue, 290)
	g.tick(0.02)
	eq(g.view_for(0).score, [0, 1])


func test_missing_second_shot_loses() -> void:
	_new()
	_shoot(0, _until(true), 400)
	g.tick(1.0)
	eq(g.view_for(0).score, [0, 0])
	g.tick(0.6)
	eq(g.view_for(0).score, [1, 0])


func test_false_cue_loses() -> void:
	_new()
	var fake := 0
	while fake == 0:
		fake = _until(false)
	_shoot(0, fake, 250)
	g.tick(0.5)
	eq(g.view_for(0).score, [0, 1])


func test_too_fast_is_foul() -> void:
	_new()
	_shoot(0, _until(true), 60)
	g.tick(0.5)
	eq(g.view_for(0).score, [0, 1])


func test_both_foul_repeats() -> void:
	_new()
	_shoot(0, 0, 0)
	_shoot(1, 0, 0)
	var round: int = g.view_for(0).round
	g.tick(0.5)
	eq(g.view_for(0).score, [0, 0])
	g.tick(3.0)
	eq(g.view_for(0).round, round + 1)


func test_handicap_flips_close_call() -> void:
	_new({}, [0.0, 0.10])
	var cue := _until(true)
	_shoot(0, cue, 200)
	_shoot(1, cue, 210)
	g.tick(0.02)
	eq(g.view_for(0).score, [0, 1])


func test_stale_cue_ignored() -> void:
	_new()
	var cue := _until(true)
	g.handle_input(0, {round = g.view_for(0).round - 1, cue = cue, ms = 300})
	g.handle_input(0, {round = g.view_for(0).round, cue = 9999, ms = 300})
	g.tick(0.5)
	eq(g.view_for(0).score, [0, 0])


func _win_round(player: int) -> void:
	_shoot(player, _until(true), 300)
	g.tick(1.6)


func test_three_wins() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_win_round(1)
	g.tick(3.0)
	eq(g.result(), {winner = 1})


func test_single_round_mode() -> void:
	_new({rounds = 1})
	_win_round(0)
	g.tick(3.0)
	eq(g.result(), {winner = 0})


func test_nobody_shoots_ends_in_draw() -> void:
	_new()
	for i in 20000:
		if not g.result().is_empty():
			break
		g.tick(0.05)
	eq(g.result(), {winner = -1})
