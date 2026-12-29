extends TestCase

const PATH := "user://test_pamet.sav"
const A: Array[String] = ["bob", "karel"]
const B: Array[String] = ["karel", "bob"]


func _state(tokens: Array[String]) -> GameState:
	var s := GameState.create({}, 1)
	s.tokens.assign(tokens)
	return s


func _clean() -> void:
	SaveFile.clear(PATH)


func test_next_match_continues() -> void:
	_clean()
	var s := _state(A)
	s.used_minigames.assign(["serif", "sumo"])
	s.minigame_memory = {rozvoz = {last_driver = 0, used = [3, 4]}}
	eq(PairMemory.write(s, PATH), OK)
	var t := _state(A)
	PairMemory.recall(t, PATH)
	eq(t.used_minigames, ["serif", "sumo"] as Array[String])
	eq(t.minigame_memory, {rozvoz = {last_driver = 0, used = [3, 4]}})
	_clean()


func test_swapped_seats_swap_roles() -> void:
	_clean()
	var s := _state(A)
	s.minigame_memory = {rozvoz = {last_driver = 0, used = [1]}}
	PairMemory.write(s, PATH)
	var t := _state(B)
	PairMemory.recall(t, PATH)
	eq(t.minigame_memory, {rozvoz = {last_driver = 1, used = [1]}}, "řídil Bob, ten teď sedí na místě 1")
	eq(s.minigame_memory.rozvoz.last_driver, 0, "běžící partie se nemění")
	_clean()


func test_other_pair_has_its_own() -> void:
	_clean()
	var s := _state(A)
	s.used_minigames.assign(["serif"])
	PairMemory.write(s, PATH)
	var other := _state(["bob", "eva"] as Array[String])
	PairMemory.recall(other, PATH)
	eq(other.used_minigames, [] as Array[String])
	other.used_minigames.assign(["deka"])
	PairMemory.write(other, PATH)
	var t := _state(A)
	PairMemory.recall(t, PATH)
	eq(t.used_minigames, ["serif"] as Array[String])
	_clean()


func test_broken_file_is_ignored() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer(Crypto.new().generate_random_bytes(80))
	f.close()
	var t := _state(A)
	PairMemory.recall(t, PATH)
	eq(t.used_minigames, [] as Array[String])
	eq(PairMemory.write(t, PATH), OK, "a znovu se založí")
	SaveFile.store(PATH, {"bob karel": 5, "x": {}})
	PairMemory.recall(t, PATH)
	eq(t.used_minigames, [] as Array[String])
	_clean()


func test_removed_game_does_not_stop_the_deck() -> void:
	var s := _state(A)
	s.used_minigames.assign(["malir", "a", "b"])
	eq(MinigameDeck.next(s, ["a", "b"] as Array[String]), "a", "naposledy bylo b")
