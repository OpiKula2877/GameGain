extends TestCase
## Sprejeři: šablony jsou vyvážené, barva zůstává, vedle a pod baterkou se platí, bez dotyku hra skončí.

const Logic := preload("res://minihry/sprejeri/logic.gd")
const STEP := 1.0 / 60.0


func _new(seed := 1) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	return g


func _start(g: Logic) -> void:
	while g._phase == "pripravit":
		g.tick(STEP)


func _until_end(g: Logic) -> float:
	var time := 0.0
	while g.result().is_empty() and time < 80.0:
		g.tick(STEP)
		time += STEP
	return time


func test_stencils_give_both_players_similar_work() -> void:
	for kind in SprayStencil.KINDS:
		var a := SprayStencil.cells(kind, 0).count(1)
		var b := SprayStencil.cells(kind, 1).count(1)
		ok(mini(a, b) > 90 and maxi(a, b) < 340, "%s: %d a %d políček" % [kind, a, b])
		ok(maxi(a, b) < mini(a, b) * 1.6, "%s: %d a %d políček" % [kind, a, b])


func test_untouched_ends_without_success() -> void:
	var g := _new()
	ok(_until_end(g) < 60.0)
	eq(g.result(), {success = false})


func test_both_halves_painted_is_success() -> void:
	var g := _new(2)
	_start(g)
	for p in 2:
		for i in g._cells[p].size():
			if g._cells[p][i] == 1:
				g._paint[p][i] = 1.0
	ok(_until_end(g) < 5.0, "hotový obraz končí hned")
	eq(g.result(), {success = true})


func test_spraying_covers_and_too_much_outside_loses() -> void:
	var g := _new(3)
	_start(g)
	var i := 0
	while g._phase == "hra" and i < 4000:
		if g._patrol == "klid":
			g.handle_input(0, {x = fposmod(i * 0.004, 1.0), y = 0.02 + 0.06 * (i / 250)})
		else:
			g.handle_input(0, {off = true})
		g.tick(STEP)
		i += 1
	ok(g._paint[0].count(0.0) < g._paint[0].size(), "něco je na zdi")
	_until_end(g)
	eq(g.result(), {success = false})


func test_light_costs_time_once() -> void:
	var g := _new(4)
	_start(g)
	while g._patrol != "sviti":
		g.tick(STEP)
	var before := g._left
	while g._patrol == "sviti":
		g.handle_input(1, {x = 0.5, y = 0.5})
		g.tick(STEP)
	eq(g._caught, [0, 1])
	ok(absf(before - g._left - Logic.PENALTY - Logic.LIGHT) < 0.1)


func test_phone_knows_neither_guard_nor_other_half() -> void:
	var g := _new(5)
	for p in 2:
		var v := g.view_for(p)
		ok(not v.has("patrol") and not v.has("cans"))
		eq(v.paint.size(), SprayStencil.W * SprayStencil.H)
