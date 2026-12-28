extends TestCase
## Tvar schodiště do Valhaly.

const LENGTHS := [30, 45, 60]


func test_points_are_evenly_spaced() -> void:
	for n: int in LENGTHS:
		var p := ValhallaGeometry.points(n)
		eq(p.size(), n + 1)
		var gap := ValhallaGeometry.total() / n
		ok(gap >= 1.5, "rozestup %f" % gap)
		for i in n:
			ok(p[i].distance_to(p[i + 1]) <= gap * 1.001, "%d: přímá vzdálenost" % i)


func test_fields_do_not_crowd() -> void:
	for n: int in LENGTHS:
		var p := ValhallaGeometry.points(n)
		for i in p.size():
			for j in range(i + 1, p.size()):
				ok(p[i].distance_to(p[j]) >= 1.3, "%d políček: %d a %d jsou u sebe" % [n, i, j])


func test_climbs_from_the_fjord_to_the_gate() -> void:
	for n: int in LENGTHS:
		var p := ValhallaGeometry.points(n)
		eq(p[0].y, 0.0)
		ok(absf(p[n].y - ValhallaGeometry.Y_TOP) < 0.001 and p[n].distance_to(ValhallaGeometry.GATE) < 3.0, "cíl je před bránou")
		for i in n:
			ok(p[i + 1].y >= p[i].y - 0.001, "%d neklesá" % i)
			ok(p[i].y < p[n].y or i == n - 1, "%d je níž než cíl" % i)


func test_parts_follow_each_other() -> void:
	var before := 0.0
	for part in ValhallaGeometry.parts():
		eq(part[1], before)
		ok(part[2] > part[1])
		before = part[2]
	eq(before, ValhallaGeometry.total())


func test_path_never_runs_into_itself() -> void:
	var total := ValhallaGeometry.total()
	var s := 0.0
	while s < total:
		var r := s + 4.6
		while r < total:
			var a := ValhallaGeometry.at(s)
			var b := ValhallaGeometry.at(r)
			ok(Vector2(a.x - b.x, a.z - b.z).length() > 2.6, "%f a %f" % [s, r])
			r += 0.4
		s += 0.4
