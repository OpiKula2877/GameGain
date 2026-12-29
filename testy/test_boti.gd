extends TestCase
## Roboti v minihrách: hrají, dohrají a těžký je lepší než lehký.

const GAMES := 6


func test_bots_play_and_finish_every_game() -> void:
	for id in games():
		if not MinigameBot.exists(id):
			continue
		var coop: bool = MinigameRegistry.create(id).info().kind == "coop"
		var solo: bool = MinigameRegistry.create(id).info().kind == "solo"
		var good := 0
		var bad := 0
		for seed in GAMES:
			var side := seed % 2
			var m := BotMatch.play(id, [0.8, 0.8] if coop else ([0.9, 0.3] if side == 0 else [0.3, 0.9]), seed)
			ok(not m.result.is_empty(), "%s nedohráli" % id)
			# Aktivitu hraje jen první, druhý se k ní nemusí dostat.
			ok((m.sent[0] if solo else m.sent.min()) > 0, "%s: někdo nehrál %s" % [id, m.sent])
			if coop:
				good += int(m.result.get("success", false))
			else:
				good += int(m.result.get("winner", -1) == side)
				bad += int(m.result.get("winner", -1) == 1 - side)
		if coop:
			ok(good >= GAMES / 2, "%s: dva slušní boti uspěli jen %d×" % [id, good])
		else:
			ok(good >= bad, "%s: těžký bot vyhrál %d×, lehký %d×" % [id, good, bad])
