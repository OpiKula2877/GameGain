extends TestCase


func test_no_repeat_and_names() -> void:
	var m := Moderator.new()
	for key: String in Data.read("moderator"):
		var last := ""
		ok(Data.read("moderator")[key].size() >= 5, "%s má aspoň 5 hlášek" % key)
		for i in 20:
			var line := m.line(key, "Brko Bob", "Kapr Karel")
			ok(line != last, "%s se neopakuje" % key)
			ok(line != "" and not line.contains("{"), line)
			last = line


func test_silent_about_stopka() -> void:
	eq(Moderator.new().line("huliva_konec", "", ""), "")
	eq(Moderator.new().line("stopka", "", ""), "")


func test_map_has_its_own_lines() -> void:
	var m := Moderator.new()
	var lines: Dictionary = Data.read("moderator")
	ok(lines.vrchol_valhala.has(m.line("vrchol", "Bob", "Kapr", "valhala").replace("Bob", "{hrac}").replace("Kapr", "{souper}")), "brána místo gauče")
	ok(lines.vyplata.has(m.line("vyplata", "", "", "valhala")), "bez vlastních hlášek platí společné")
	ok(lines.start.has(m.line("start", "", "", "kopec")))


func test_every_map_has_its_king() -> void:
	eq(["sidliste", "kopec", "valhala"].map(MapKing.title), ["Král sídliště", "Král kopce", "Vládce Valhaly"])
