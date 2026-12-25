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
