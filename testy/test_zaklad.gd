extends TestCase
## Rozhraní, na kterých stojí mapa, UI a všechny minihry.


func test_registry_lists_folders() -> void:
	var ids := MinigameRegistry.ids()
	for id in ["serif", "pretahovana", "minove_pole", "telepatie"]:
		ok(ids.has(id), id)
	ok(not ids.has("malir"), "malování se slovy už ve hře není")
	for id in ids:
		for part in ["logic", "phone", "pc"]:
			ok(ResourceLoader.exists("res://minihry/%s/%s.gd" % [id, part]), "%s/%s" % [id, part])


func test_maps_share_one_base() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var map := BoardMap.create("kopec", Board.generate(30, random))
	ok(map is Hill)
	ok(map is BoardMap)
	map.free()
	map = BoardMap.create("sidliste", Board.generate(30, random))
	ok(map is Estate)
	map.free()


func test_heading_font_knows_czech() -> void:
	var font: Font = load("res://ui/pisma/Bungee-Regular.ttf")
	for c in "ěščřžýáíéúůťďňóĚŠČŘŽÝÁÍÉÚŮŤĎŇÓ":
		ok(font.has_char(c.unicode_at(0)), c)
	eq(Ui.heading("Ahoj").get_theme_font("font"), font)


func test_nobody_types_in_minigames() -> void:
	for id in MinigameRegistry.ids():
		var s := MinigameRegistry.phone_screen(id)
		tree.root.add_child(s)
		eq(s.find_children("*", "LineEdit", true, false).size(), 0, id)
		eq(s.find_children("*", "TextEdit", true, false).size(), 0, id)
		s.queue_free()


func test_every_game_names_its_controls_and_sample() -> void:
	var known := ["joystick", "tlacitko", "podrzeni", "svih", "tah", "naklon", "vyber", "kolecko", "posuvnik", "klepani"]
	for id in MinigameRegistry.ids():
		var controls: Array = MinigameRegistry.create(id).info().get("controls", [])
		ok(not controls.is_empty(), "%s má ovládání" % id)
		for c in controls:
			ok(known.has(c), "%s: %s" % [id, c])
		var sample: GameSample = GameSample.of(id)
		ok(sample != null, "%s má vzorek" % id)
		if sample:
			var moments := sample.moments()
			ok(moments.size() >= 3, "%s má začátek, průběh a konec" % id)
			for m: Dictionary in moments:
				ok(m.has("pc") and m.phones.size() == 2 and m.wait > 0.0, id)


func test_joystick_games_turn_the_phone() -> void:
	for id in MinigameRegistry.ids():
		var info := MinigameRegistry.create(id).info()
		if info.controls.has("joystick"):
			eq(info.get("landscape", false), true, id)


func test_scene_hud() -> void:
	var hud := SceneHud.new()
	tree.root.add_child(hud)
	hud.title("Nadpis")
	hud.note("Poznámka")
	hud.corner(1, "Karel", "vede")
	hud.clock(5.0, 20.0)
	hud.score(0, 2, 3)
	hud.verdict("Remíza", Ui.GOLD)
	var texts := hud.find_children("*", "Label", true, false).filter(
			func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)
	for part in ["Nadpis", "Poznámka", "Karel", "vede", "5", "Remíza"]:
		ok(texts.any(func(t: String) -> bool: return t.contains(part)), part)
	hud.title("")
	hud.clock(-1.0, 20.0)
	hud.verdict("", Ui.GOLD)
	texts = hud.find_children("*", "Label", true, false).filter(
			func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)
	ok(not texts.has("Nadpis") and not texts.has("5") and not texts.has("Remíza"), "prázdné se schová")
	hud.queue_free()


func test_phone_knows_the_player_after_late_return() -> void:
	# Telefon se vrátí až při odhalení, kdy pohled obsahuje miny obou hráčů.
	var s: PhoneScreen = load("res://ovladac/screens/minigame.gd").new()
	tree.root.add_child(s)
	s.show_view({id = "minove_pole", player = 1, game = {phase = "odhaleni", left = 2.0, scores = [5, 0],
			done = [true, true], hit = [-1, 9], opened_0 = [], opened_1 = [], mines_0 = [1, 2, 3], mines_1 = [4, 5, 6]}})
	ok(s.find_children("*", "Label", true, false).any(
			func(l: Label) -> bool: return l.text.contains("BUM")), "hráč 1 šlápl na minu")
	s.queue_free()
