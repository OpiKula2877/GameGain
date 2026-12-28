extends TestCase


func _board(length: int) -> Board:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Board.generate(length, rng)


func test_stands() -> void:
	eq(_board(30).stands, [8, 15, 23])
	eq(_board(45).stands, [9, 18, 27, 36])
	eq(_board(60).stands, [9, 17, 26, 34, 43, 51])


func test_ends_and_passing() -> void:
	var b := _board(45)
	eq(b.fields.size(), 46)
	eq(b.fields[0], "start")
	eq(b.fields[45], "vrchol")
	eq(b.stands_between(8, 9), [0])
	eq(b.stands_between(9, 14), [])
	eq(b.stands_between(17, 18), [1])


func test_field_shares() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := {}
	for i in 400:
		for f in Board.generate(60, rng).fields.slice(1, 60):
			n[f] = n.get(f, 0) + 1
	var total := 400.0 * 59
	for pair in [["vyplata", 0.42], ["pokuta", 0.20], ["klid", 0.17], ["huliva", 0.07], ["aktivita", 0.14]]:
		ok(absf(n.get(pair[0], 0) / total - pair[1]) < 0.01, pair[0])
