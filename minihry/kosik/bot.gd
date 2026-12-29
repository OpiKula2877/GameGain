class_name KosikBot
extends MinigameBot
## Robot na Nákupní košík pro měření vyváženosti a snímky. skill 0 až 1 je paměť a rychlost prstu.
## Řadu si pamatuje z PC jako hráč, délku klepnutí měří telefon a zprávy letí po síti se zpožděním.

const STEP := 1.0 / 30.0

var delay := 0.05

var _next := 0.0
var _typed := 0
var _round := -1
var _on_the_way: Array[Dictionary] = []


## Volá se s každým krokem, vrátí klepnutí, která právě dorazila. pc je pohled PC, tedy to, co bylo na pásu.
func play(view: Dictionary, pc: Dictionary) -> Array:
	if view.round != _round:
		_round = view.round
		_typed = 0
		_next = _rng.randf_range(0.6, 1.0)
	if view.phase == "vstup" and view.state == "pise" and _typed < view.length and view.clock >= _next:
		var item: String = pc.row[_typed]
		if _rng.randf() < _slip(_typed, view.length):
			item = pc.row[_rng.randi() % pc.row.size()]
		_on_the_way.append({at = delay, data = {item = item, ms = int(view.clock * 1000.0)}})
		_typed += 1
		_next = view.clock + lerpf(0.75, 0.4, _skill) * _rng.randf_range(0.7, 1.4)
	var out := []
	for m in _on_the_way:
		m.at -= STEP
		if m.at <= 0.0:
			out.append(m.data)
	_on_the_way = _on_the_way.filter(func(m: Dictionary) -> bool: return m.at > 0.0)
	return out


## Začátek a konec řady se pamatuje líp než prostředek a dlouhá řada hůř.
func _slip(index: int, length: int) -> float:
	var middle := 1.0 - absf(index - (length - 1) * 0.6) / length
	return clampf((length - 2.0 - 3.0 * _skill) * 0.075 * middle, 0.004, 0.6)


## Pro hru jednoho: řada projela po pásu na PC, robot ji ťuká zpaměti.
func act(phone: Dictionary, pc: Dictionary) -> Array:
	return play(phone, pc)


func pace() -> float:
	return STEP


# --- Měření ---

static func play_match(logic: GDScript, skills: Array, seed: int, delays := [0.05, 0.05]) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var g: Minigame = logic.new()
	g.setup({rng = random})
	var bots := [KosikBot.new(0, skills[0], seed * 7 + 3), KosikBot.new(1, skills[1], seed * 13 + 11)]
	var time := 0.0
	while g.result().is_empty():
		if g._phase == "vstup":
			var pc := g.view_for(Minigame.PC)
			for i in 2:
				var b: KosikBot = bots[(i + seed) % 2]
				b.delay = delays[b.me]
				for data: Dictionary in b.play(g.view_for(b.me), pc):
					g.handle_input(b.me, data)
		g.tick(STEP)
		time += STEP
	return {winner = g.result().winner, time = time, round = g._round}


static func series(logic: GDScript, skills: Array, count: int, delays := [0.05, 0.05]) -> Dictionary:
	var out := {wins = [0, 0, 0], ended = [0, 0, 0, 0], shortest = INF, longest = 0.0, average = 0.0}
	for seed in count:
		var m := play_match(logic, skills, seed, delays)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.ended[m.round] += 1
		out.shortest = minf(out.shortest, snappedf(m.time, 0.1))
		out.longest = maxf(out.longest, snappedf(m.time, 0.1))
		out.average += m.time / count
	return out
