extends TestCase


func test_boundaries() -> void:
	for pair in [[0, 1], [39, 1], [40, 2], [69, 2], [70, 3], [89, 3], [90, 4], [99, 4]]:
		eq(HulivaDice.from_percent(pair[0]), pair[1], "p=%d" % pair[0])


func test_distribution() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 420
	var n := [0, 0, 0, 0]
	for i in 100000:
		n[HulivaDice.roll(rng) - 1] += 1
	for i in 4:
		ok(absf(n[i] / 100000.0 - [0.4, 0.3, 0.2, 0.1][i]) < 0.01, "číslo %d" % (i + 1))
