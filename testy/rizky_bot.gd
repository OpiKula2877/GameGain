class_name RizkyBot
extends RefCounted
## Robot na řízky pro měření vyváženosti a pro snímky. skill 0 až 1 je rychlost a přesnost tahu.
## Vidí jen to, co telefon, a tah dorazí po síti s vlastním zpožděním.

const Logic := preload("res://minihry/rizky/logic.gd")
const STEP := 1.0 / 30.0
## Jak blízko tahu kus musí být. Budík má na telefonu menší plochu.
const NEAR := 0.1
const NEAR_ALARM := 0.07

var me: int
var delay := 0.05

var _skill: float
var _rng := RandomNumberGenerator.new()
var _rest := 0.0
var _on_the_way: Array[Dictionary] = []


func _init(player: int, skill: float, seed: int) -> void:
	me = player
	_skill = skill
	_rng.seed = seed


## Volá se s každým krokem, vrátí tahy, které právě dorazily.
func play(view: Dictionary) -> Array:
	_rest -= STEP
	if _rest <= 0.0 and view.ready_in <= 0.0 and not view.over and view.stun[me] <= 0.0:
		var ids := _stroke(view.flying)
		if not ids.is_empty():
			_on_the_way.append({at = delay, ids = ids})
			_rest = lerpf(1.05, 0.5, _skill) * _rng.randf_range(0.7, 1.3)
	var out := []
	for m in _on_the_way:
		m.at -= STEP
		if m.at <= 0.0:
			out.append({cut = m.ids})
	_on_the_way = _on_the_way.filter(func(m: Dictionary) -> bool: return m.at > 0.0)
	return out


## Tah mezi dvěma kusy, které se vyplatí nejvíc. Horší hráč míří hůř a budíku si všimne pozdě.
func _stroke(flying: Array) -> Array:
	var food := flying.filter(func(f: Dictionary) -> bool: return f.kind != "budik" and f.age > lerpf(0.55, 0.3, _skill))
	if food.is_empty():
		return []
	var best := []
	var most := -INF
	for a: Dictionary in food:
		for b: Dictionary in food:
			var ids := _on_line(flying, Logic.place(a), Logic.place(b))
			var worth := _rng.randf() * 1.5
			for f: Dictionary in flying:
				if ids.has(f.id):
					worth += Logic.POINTS[f.kind] if f.kind != "budik" or _rng.randf() < lerpf(0.3, 0.95, _skill) else 0
			if worth > most:
				most = worth
				best = ids
	return best.filter(func(_id: int) -> bool: return _rng.randf() < lerpf(0.55, 0.92, _skill)) if most > 0.0 else []


static func _on_line(flying: Array, a: Vector2, b: Vector2) -> Array:
	return flying.filter(func(f: Dictionary) -> bool:
		var at := Logic.place(f)
		return Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < (NEAR_ALARM if f.kind == "budik" else NEAR)
	).map(func(f: Dictionary) -> int: return f.id)


# --- Měření ---

static func play_match(logic: GDScript, skills: Array, seed: int, delays := [0.05, 0.05]) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var g: Minigame = logic.new()
	g.setup({rng = random, handicap = [0.0, 0.0] as Array[float]})
	var bots := [RizkyBot.new(0, skills[0], seed * 7 + 3), RizkyBot.new(1, skills[1], seed * 13 + 11)]
	var time := 0.0
	while g.result().is_empty():
		for i in 2:
			var b: RizkyBot = bots[(i + seed) % 2]
			b.delay = delays[b.me]
			for data: Dictionary in b.play(g.view_for(b.me)):
				g.handle_input(b.me, data)
		g.tick(STEP)
		time += STEP
	return {winner = g.result().winner, time = time, scores = g.view_for(Minigame.PC).scores}


static func series(logic: GDScript, skills: Array, count: int, delays := [0.05, 0.05], first := 0) -> Dictionary:
	var out := {wins = [0, 0, 0], points = [0.0, 0.0], most = 0, time = 0.0}
	for seed in range(first, first + count):
		var m := play_match(logic, skills, seed, delays)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.most = maxi(out.most, m.scores.max())
		out.time = snappedf(m.time, 0.1)
		for p in 2:
			out.points[p] = snappedf(out.points[p] + m.scores[p] / float(count), 0.01)
	return out
