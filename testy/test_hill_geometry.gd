extends TestCase


func test_points() -> void:
	for n in [30, 45, 60]:
		var p := HillGeometry.points(n)
		eq(p.size(), n + 1)
		var d := []
		for i in n:
			d.append(p[i].distance_to(p[i + 1]))
			ok(p[i + 1].y > p[i].y, "stoupá")
		ok(d.max() / d.min() < 1.25, "rovnoměrný rozestup %f" % (d.max() / d.min()))


func test_ends() -> void:
	var p := HillGeometry.points(45)
	ok(p[0].is_equal_approx(Vector3(10, 0, 0)))
	ok(is_equal_approx(p[45].y, 8.0))
	ok(is_equal_approx(Vector2(p[45].x, p[45].z).length(), 1.5))


func test_terrain_carries_path() -> void:
	for p in HillGeometry.points(60):
		var h := HillGeometry.height_at(atan2(p.z, p.x), Vector2(p.x, p.z).length())
		ok(absf(h - p.y) < 0.08, "bod %s terén %f" % [p, h])


func test_first_turn_has_full_width() -> void:
	# Vnější okraj první otáčky nesmí spadnout dolů uprostřed cesty.
	for i in range(1, 20):
		var p := HillGeometry.at(i / 60.0)
		var h := HillGeometry.height_at(atan2(p.z, p.x), Vector2(p.x, p.z).length() + 0.8)
		ok(absf(h - p.y) < 0.02, "bod %d: cesta %f, okraj %f" % [i, p.y, h])
