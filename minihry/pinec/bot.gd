class_name PinecBot
extends MinigameBot
## Robot na betonový pinec pro měření vyváženosti a pro snímky. skill 0 až 1 je postřeh, odhad a klid ruky.
## Kouká na starší obraz a jeho prst dorazí po síti s vlastním zpožděním.

const Logic := preload("res://minihry/pinec/logic.gd")
const STEP := 1.0 / 30.0

## Zpoždění sítě v sekundách.
var delay := 0.05

var _seen: Array[Dictionary] = []
var _on_the_way: Array[Dictionary] = []
var _finger := 0.0
var _error := 0.0
var _offset := 0.0
var _swing := 0.0
var _hits := -1
var _since := 0.0
var _clock := 0.0
var _serve_way := 0.0


func _init(player := 0, skill := 0.6, seed := 0) -> void:
	super(player, skill, seed)
	_serve_way = _rng.randf() * TAU


## Volá se s každým krokem hry, vrátí vstupy, které právě dorazily.
func play(view: Dictionary) -> Array:
	_seen.append(view)
	if _seen.size() > 1 + roundi(lerpf(0.30, 0.13, _skill) / STEP):
		_seen.pop_front()
	_since += STEP
	_clock += STEP
	if _since >= 0.049:
		_on_the_way.append({at = delay, data = _think(_seen[0], view)})
		_since = 0.0
	var out := []
	for m in _on_the_way:
		m.at -= STEP
		if m.at <= 0.0:
			out.append(m.data)
	_on_the_way = _on_the_way.filter(func(m: Dictionary) -> bool: return m.at > 0.0)
	return out


func _think(v: Dictionary, now: Dictionary) -> Dictionary:
	var ball: Dictionary = v.ball
	var target := 0.0
	var push := 0.0
	if v.phase == "vymena" and ball.owner != me:
		if v.rally != _hits:
			_hits = v.rally
			_error = _rng.randfn() * lerpf(0.5, 0.17, _skill) * pow(Logic.START_FLIGHT / ball.flight, 1.3)
			# Míří okrajem pálky dál od soupeře, lepší hráč odvážněji.
			var foe: float = v.paddles[1 - me]
			_offset = (signf(foe) if absf(foe) > 0.3 else (1.0 if _rng.randf() < 0.5 else -1.0)) * Logic.REACH * lerpf(0.1, 0.5, _skill) * _rng.randf()
			_swing = _rng.randfn() * lerpf(0.8, 2.6, _skill)
		# Přímka ze zatím viděného letu, faleš odhalí až pozdě.
		var k: float = ball.t
		var slope: float = (ball.at.y - ball.from.y) / maxf(k, 0.12)
		target = clampf(ball.from.y + slope, -1.5, 1.5) * lerpf(0.4, 1.0, clampf(k * 3.0, 0.0, 1.0)) + _error + _offset
		if k > 0.72:
			push = _swing
	elif v.phase == "podani" and now.server == me:
		target = sin(_clock * 1.7 + _serve_way) * 1.2
	else:
		target = _finger * 0.6
	var before := _finger
	var fastest := lerpf(3.2, 6.5, _skill) * 0.05
	_finger = clampf(_finger + clampf(target - _finger, -fastest, fastest), -Logic.HALF.y, Logic.HALF.y)
	return {y = Logic.to_finger(_finger), v = (_finger - before) / 0.05 / (Logic.HALF.y * 2.0) + push,
			at = roundi((_clock - delay) * 1000.0), live = true}


## Pro hru jednoho: robot kouká na společnou obrazovku.
func act(_phone: Dictionary, pc: Dictionary) -> Array:
	return play(pc)


func pace() -> float:
	return STEP


# --- Měření ---

static func play_match(logic: GDScript, skills: Array, seed: int, delays := [0.05, 0.05]) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var g: Minigame = logic.new()
	g.setup({rng = random, handicap = [0.0, 0.0] as Array[float]})
	var bots := [PinecBot.new(0, skills[0], seed * 7 + 3), PinecBot.new(1, skills[1], seed * 13 + 11)]
	for p in 2:
		bots[p].delay = delays[p]
	var time := 0.0
	var longest := 0
	while g.result().is_empty():
		var v := g.view_for(Minigame.PC)
		longest = maxi(longest, v.rally)
		for i in 2:
			var b: PinecBot = bots[(i + seed) % 2]
			for data: Dictionary in b.play(v):
				g.handle_input(b.me, data)
		g.tick(STEP)
		time += STEP
	var end := g.view_for(Minigame.PC)
	return {winner = g.result().winner, time = time, scores = end.scores, hits = end.hits[0] + end.hits[1], longest = longest}


static func series(logic: GDScript, skills: Array, count: int, delays := [0.05, 0.05], first := 0) -> Dictionary:
	var out := {wins = [0, 0, 0], times = [], rally = 0.0, longest = 0, by_points = 0}
	var hits := 0
	var points := 0
	for seed in range(first, first + count):
		var m := play_match(logic, skills, seed, delays)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.times.append(snappedf(m.time, 0.1))
		out.longest = maxi(out.longest, m.longest)
		out.by_points += int(m.scores.max() >= 5)
		hits += m.hits
		points += m.scores[0] + m.scores[1]
	out.rally = snappedf(hits / float(maxi(1, points)), 0.1)
	out.times.sort()
	out.times = [out.times[count / 10], out.times[count / 2], out.times[count * 9 / 10]]
	return out
