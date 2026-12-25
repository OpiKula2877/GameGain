extends TestCase


func test_matches() -> void:
	for c in [["Žirafa", "žirafa", true], ["zirafa", "žirafa", true], ["zirava", "žirafa", true],
			["zizava", "žirafa", false], ["pas", "pes", false], ["PES", "pes", true],
			["  kočičí  hrad ", "kočičí hrad", true], ["", "pes", false], ["žiraf", "žirafa", true],
			["žirafka", "žirafa", true], ["dabel", "ďábel", true]]:
		eq(WordMatch.matches(c[0], c[1]), c[2], str(c))


func test_normalize() -> void:
	eq(WordMatch.normalize(" Příliš  ŽLUŤOUČKÝ kůň, úpěl ďábelské ódy! "), "prilis zlutoucky kun upel dabelske ody")
