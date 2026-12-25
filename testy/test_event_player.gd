extends TestCase


func test_plays_in_order() -> void:
	var player := EventPlayer.new()
	tree.root.add_child(player)
	var log := []
	player.handlers = {
		"a": func(e):
			ok(player.busy, "během přehrávání")
			await tree.create_timer(0.05).timeout
			log.append(e.n),
		"b": func(e): log.append(e.n),
	}
	player.finished.connect(func(): log.append("konec"))
	player.play([{e = "a", n = 1}, {e = "neznama"}, {e = "b", n = 2}] as Array[Dictionary])
	player.play([{e = "b", n = 3}] as Array[Dictionary])
	ok(player.busy)
	await tree.create_timer(0.4).timeout
	eq(log, [1, 2, 3, "konec"])
	ok(not player.busy)
	player.queue_free()


func test_stuck_handler_is_skipped() -> void:
	var player := EventPlayer.new()
	tree.root.add_child(player)
	player.limit = 0.2
	var log := []
	player.handlers = {"a": func(_e): await tree.create_timer(30.0).timeout}
	player.finished.connect(func(): log.append("konec"))
	player.play([{e = "a"}] as Array[Dictionary])
	await tree.create_timer(0.6).timeout
	eq(log, ["konec"])
	player.queue_free()
