class_name BounceColors
## Barva střely podle toho, kolik odrazů jí zbývá. Stejně svítí i nabité dělo a tlačítko na telefonu.

const STEPS := {0: Color("fff1cf"), 1: Color("a8f04a"), 2: Color("35e07c"), 3: Color("4a9dff"), 4: Color("a56bff"), 5: Color("ff4fd0"),
		6: Color("ffe02e"), 7: Color("ff8a1f"), 8: Color("ff3b3b")}


static func of(left: int) -> Color:
	var out: Color = STEPS[0]
	for from: int in STEPS:
		if left >= from:
			out = STEPS[from]
	return out


static func text(left: int) -> String:
	return "Střely se neodrážejí" if left == 0 else "Odrazy střel: %d×" % left
