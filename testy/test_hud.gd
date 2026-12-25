extends TestCase


func _state() -> GameState:
	var s := GameState.create({}, 3)
	s.round = 4
	for i in 2:
		s.players[i].pawn = ["bob", "kapr"][i]
		s.players[i].clubs = 3
	return s


func test_finale_does_not_spoil_bonuses() -> void:
	var hud := Hud.new()
	tree.root.add_child(hud)
	hud.refresh(_state(), [{clubs = 1, money = 14}, {clubs = 0, money = 53}])
	ok(hud._panels[0].money.text.begins_with(GameFlow.clubs_text(1)), hud._panels[0].money.text)
	ok(hud._panels[1].money.text.begins_with(GameFlow.clubs_text(0)), hud._panels[1].money.text)
	ok(not hud._brawl.visible, "po gongu už žádná rvačka nebude")
	hud.refresh(_state())
	ok(hud._panels[0].money.text.begins_with(GameFlow.clubs_text(3)))
	ok(hud._brawl.visible)
	hud.queue_free()
