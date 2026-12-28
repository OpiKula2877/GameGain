class_name UiSamples
## Pohledy a stavy, na kterých se zkouší a fotí obrazovky telefonu i PC.


## Obrazovka telefonu -> pohledy, které umí přijít od Herny.
static func phone_views() -> Dictionary:
	var rules := {title = "Půlnoční pizza", kind = "coop", stake = "O všechno", ready = false, controls = ["vyber"],
			rules = "Oba tajně vyberte 3 přísady ze 8. Čím víc společných, tím líp."}
	return {
		"lobby": [{text = "Nastavte hru myší na PC."}, {text = "Čekáme na druhého."}],
		"cekej": [{title = "Koukej na PC", text = ""}, {title = "Na tahu je Trpaslík Zdenda", text = "12 prachů, 2 Palice"},
				{title = "Huliva", text = "Hází Trpaslík Zdenda. Tvař se soucitně."}],
		"pauza": [{waiting_for = ""}, {waiting_for = "Trpaslík Zdenda"}],
		"figurky": [{mine = "", taken = ""}, {mine = "bob", taken = "kapr"}],
		"hod": [{title = "Jsi na tahu", text = "12 prachů, 2 Palice"}, {title = "Kdo začne?", text = "Vyšší číslo jde první."}],
		"stanek": [{price = 20, money = 34, missing = 0}, {price = 14, money = 9, missing = 5}],
		"huliva": [{rolled = false, value = 0, take = 0, text = ""}, {rolled = true, value = 3, take = 3, text = ""},
				{rolled = true, value = 4, take = 1, text = ""},
				{rolled = true, value = 0, take = 0, text = "Zazpívej refrén poslední písničky, kterou si pamatuješ. Falešně to nevadí, potichu ano."}],
		"pravidla": [rules, rules.merged({title = "Sumo na gauči", kind = "duel", stake = "O Hulivu", ready = false, landscape = true,
				controls = ["joystick", "tlacitko"], rules = "Vystrkej soupeře z gauče. Dvě shození stačí."}, true),
				rules.merged({title = "Minové pole", kind = "duel", rules = "Schovej 3 miny. Pak odkrývej soupeřovo pole: každé políčko je bod, mina bere všechno. Přestat jde kdykoli."}, true),
				rules.merged({title = "Automat", kind = "solo", stake = "Až 6 prachů", controls = ["tlacitko"], rules = "Zastav válce. Tři stejné berou nejvíc."}, true)],
		"finale": [{tie = false, text = "42 prachů, 3 Palice"}, {tie = true, text = "12 prachů, 1 Palice"}],
		"statistiky": [{won = true, puffs = 7, wins = 5, earned = 64, spent = 40}, {won = false, puffs = 10, wins = 2, earned = 38, spent = 20}],
	}


## Partie uprostřed hry.
static func state() -> GameState:
	var s := GameState.create({}, 3)
	s.round = 4
	for i in 2:
		var p := s.players[i]
		p.pawn = ["zdenda", "babka"][i]
		p.name = Data.pawn(p.pawn).name
		p.pos = [14, 11][i]
		p.clubs = [2, 1][i]
		p.money = [17, 34][i]
		p.puffs = [6, 9][i]
		p.earned = [64, 52][i]
		p.spent = [40, 20][i]
		p.wins = [3, 1][i]
	return s


static func finale() -> Dictionary:
	return {before = [{clubs = 2, money = 17}, {clubs = 1, money = 34}], winner = 0, bonuses = [
			{id = "zhulenec", title = "Zhulenec večera", unit = "Hozené potahy", value = 9, winners = [1]},
			{id = "prachova", title = "Prachová Palice", unit = "Vydělané prachy", value = 64, winners = [0]},
			{id = "rvackova", title = "Rvačková Palice", unit = "Vyhrané minihry", value = 3, winners = [0]}],
			after = [{clubs = 4, money = 17}, {clubs = 2, money = 34}]}
