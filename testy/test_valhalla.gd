extends TestCase
## Mapa Schody do Valhaly: tvar cesty, brány s obřím brkem, stánky a volný výhled kamery.

const LENGTHS := [30, 45, 60]


func _box(name: String) -> AABB:
	var root := Node3D.new()
	var box := SightCheck.bounds(Look.add(root, name), root)
	root.free()
	return box


## Rozměry, se kterými počítá mapa i minihra: křídla mají závěs v počátku a vyplní otvor rámu.
func test_gate_models_fit_together() -> void:
	var left := _box("valhala_brana_leva")
	var right := _box("valhala_brana_prava")
	ok(absf(left.end.x - 2.2) < 0.03 and left.position.x > -0.1, "levé křídlo %s" % left)
	ok(absf(right.position.x + 2.2) < 0.03 and right.end.x < 0.1, "pravé křídlo %s" % right)
	var frame := _box("valhala_brana_ram")
	ok(frame.size.y > left.size.y + 1.0 and frame.position.y > -0.01, "rám %s" % frame)
	var joint := _box("valhala_brko")
	ok(joint.size.y > 4.8 and joint.size.y < 5.6, "brko je obří: %s" % joint)
	ok(absf(_box("valhala_schod").end.y) < 0.08, "po schodu se chodí ve výšce 0")
