extends TestCase


func test_seats() -> void:
	var s := Seats.new()
	eq(s.claim("a", 10), 0)
	eq(s.claim("b", 11), 1)
	eq(s.claim("c", 12), -1, "třetí zařízení")
	eq(s.release(10), 0)
	eq(s.all_connected(), false)
	eq(s.claim("c", 12), -1, "sedadlo zůstává vlastníkovi")
	eq(s.claim("a", 13), 0)
	eq(s.peer_of(0), 13)
	eq(s.all_connected(), true)
	eq(s.claim("a", 14), 0)
	eq(s.release(13), -1, "staré spojení nic neuvolní")
	eq(s.player_of(14), 0)
	eq(s.player_of(99), -1)


func test_arrange_returns_phones_to_saved_seats() -> void:
	var s := Seats.new()
	s.claim("karel", 10)
	s.claim("bob", 11)
	s.arrange(["bob", "karel"])
	eq(s.peer_of(0), 11, "Bob zpět na prvním místě")
	eq(s.player_of(10), 1)
	eq(s.tokens(), ["bob", "karel"] as Array[String])
	s.arrange(["bob", "karel"])
	eq(s.peer_of(0), 11, "podruhé už nic neprohodí")
	s.arrange(["", ""])
	eq(s.peer_of(0), 11, "nová hra nic neprohodí")


func test_arrange_with_one_new_phone() -> void:
	var s := Seats.new()
	s.claim("karel", 10)
	s.claim("novy", 11)
	s.arrange(["bob", "karel"])
	eq(s.player_of(10), 1, "Karel dostane své místo")
	eq(s.player_of(11), 0, "nový telefon to volné")
