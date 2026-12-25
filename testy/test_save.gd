extends TestCase

const PATH := "user://test_hra.sav"


func test_roundtrip() -> void:
	var s := GameState.create({length = 30, interval = 1}, 77)
	s.players[0].money = 33
	s.players[1].at_top = true
	s.round = 4
	s.used_minigames.append("serif")
	Economy.buy(s, 0, 1)
	s.rng.randi()
	eq(SaveFile.write(s, PATH), OK)
	var t := SaveFile.read(PATH)
	eq(t.to_dict(), s.to_dict())
	for i in 3:
		eq(t.rng.randi(), s.rng.randi(), "náhoda pokračuje stejně")
	SaveFile.clear(PATH)
	ok(SaveFile.read(PATH) == null, "po smazání nic není")


func test_broken_save() -> void:
	ok(SaveFile.read("user://neexistuje.sav") == null, "chybějící")
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer(Crypto.new().generate_random_bytes(20))
	f.close()
	ok(SaveFile.read(PATH) == null, "náhodné bajty")
	SaveFile.store(PATH, {})
	ok(SaveFile.read(PATH) == null, "prázdný slovník")
	var old := GameState.create({}, 1).to_dict()
	old.version = 0
	SaveFile.store(PATH, old)
	ok(SaveFile.read(PATH) == null, "stará verze")
	SaveFile.write(GameState.create({}, 1), PATH)
	var bytes := FileAccess.get_file_as_bytes(PATH)
	f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer(bytes.slice(0, bytes.size() / 2))
	f.close()
	ok(SaveFile.read(PATH) == null, "useknutý soubor")
	SaveFile.clear(PATH)


func test_save_remembers_phones() -> void:
	var s := GameState.create({}, 1)
	s.tokens = ["bob", "karel"]
	SaveFile.write(s, PATH)
	eq(SaveFile.read(PATH).tokens, ["bob", "karel"] as Array[String])
	SaveFile.clear(PATH)
