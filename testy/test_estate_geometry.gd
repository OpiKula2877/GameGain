extends TestCase
## Tvar cesty na sídlišti.

const LENGTHS := [30, 45, 60]


func test_points_are_evenly_spaced() -> void:
	for n: int in LENGTHS:
		var p := EstateGeometry.points(n)
		eq(p.size(), n + 1)
		var spots := EstateGeometry.spots(n)
		var gap := EstateGeometry.total() / n
		ok(gap >= 1.4, "rozestup %f" % gap)
		for i in n:
			ok(absf((spots[i + 1] - spots[i]) / gap - 1.0) < 0.03, "%d: rozestup po cestě" % i)
			ok(p[i].distance_to(p[i + 1]) <= gap * 1.03, "%d: přímá vzdálenost" % i)
			ok(p[i].distance_to(EstateGeometry.at(spots[i])) < 0.01, "%d leží na cestě" % i)


func test_fields_do_not_crowd() -> void:
	for n: int in LENGTHS:
		var p := EstateGeometry.points(n)
		for i in p.size():
			for j in range(i + 1, p.size()):
				ok(p[i].distance_to(p[j]) >= 1.3, "%d políček: %d a %d jsou u sebe" % [n, i, j])


func test_climbs_to_the_roof() -> void:
	for n: int in LENGTHS:
		var p := EstateGeometry.points(n)
		eq(p[0].y, 0.0)
		for i in n:
			ok(p[i].y < p[n].y, "%d je níž než cíl" % i)
			ok(p[i + 1].y >= p[i].y - 0.001, "%d neklesá" % i)


func test_sections_follow_each_other() -> void:
	eq(EstateGeometry.SECTIONS, ["zastavka", "dvur", "pasaz", "leseni", "strecha"])
	for n: int in LENGTHS:
		var seen: Array[String] = []
		for s in EstateGeometry.spots(n):
			var name := EstateGeometry.section(s)
			if seen.is_empty() or seen[-1] != name:
				seen.append(name)
		eq(seen, Array(EstateGeometry.SECTIONS, TYPE_STRING, "", null), "%d políček" % n)


func test_path_never_runs_into_itself() -> void:
	# Dvě místa cesty, která jsou po cestě daleko, mají mezi sebou místo na figurku.
	var total := EstateGeometry.total()
	var s := 0.0
	while s < total:
		var r := s + 3.4
		while r < total:
			var a := EstateGeometry.at(s)
			var b := EstateGeometry.at(r)
			ok(Vector2(a.x - b.x, a.z - b.z).length() > 1.55 or absf(a.y - b.y) > 1.9, "%f a %f" % [s, r])
			r += 0.4
		s += 0.4
