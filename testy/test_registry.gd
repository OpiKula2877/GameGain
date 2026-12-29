extends TestCase


func test_every_minigame_is_complete() -> void:
	ok(MinigameRegistry.ids().has("serif"), "Šerif je potřeba pro rozstřel")
	for id in games():
		var g := MinigameRegistry.create(id)
		var info := g.info()
		eq(info.id, id)
		ok(info.title != "" and info.rules != "" and info.kind in ["duel", "coop", "solo"], id)
		var rng := RandomNumberGenerator.new()
		g.setup({rng = rng, data = {}, handicap = [0.0, 0.0] as Array[float]})
		var pc := MinigameRegistry.pc_screen(id)
		var phone := MinigameRegistry.phone_screen(id)
		tree.root.add_child(pc)
		tree.root.add_child(phone)
		for i in 30:
			pc.show_view(g.view_for(Minigame.PC))
			phone.show_view(g.view_for(0).merged({me = 0}))
			g.tick(0.7)
			await tree.process_frame
		pc.queue_free()
		phone.queue_free()
