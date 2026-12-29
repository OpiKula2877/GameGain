extends Minigame
## Holubí nálet: dva jezdci na holubech shazují náklad na auta, prádlo a chodce.
##
## Vstup: {x, y} páka od -1 do 1 (y míří dolů po obrazovce), {drop = true} náklad.
## Pohled má základ z Rounds. Telefon navíc load a charge, PC navíc birds, speed, load, bumps,
## drops [{id, owner, from, to, t}], targets [{id, kind, at, move, dirty = -1 | hráč}] a
## splats [{id, at, owner, points, target}] z poslední chvíle. Plocha je 2 × HALF, střed v nule.

const READY := 3.0
const SECONDS := 35.0
const SHOW_SECONDS := 2.6
const HALF := Vector2(10.0, 5.6)
const SPEED := 7.0
const LOAD := 3
const RELOAD := 1.1
const FLIGHT := 0.45
## Poloměr holuba při strkání a jak prudce se od sebe odrazí.
const BIRD := 0.8
const BUMP := 5.5
## Body a poloměr zásahu.
const KINDS := {auto = [2, 1.0], chodec = [3, 0.6], pradlo = [1, 1.1], kabriolet = [5, 0.9]}
const ROADS: Array[float] = [-1.6, 1.6]
const CAR_SPEED := 3.4
## Kabriolet jede prostředkem, takže nikoho nepředjíždí skrz.
const GOLD_SPEED := 4.6
## Chodníkové proudy: [y, rychlost]. V proudu jdou všichni stejně, proto do sebe nenarazí.
const WALKS := [[-4.0, 1.1], [-3.1, -1.4], [3.1, 1.4], [4.0, -1.1]]
const LINES: Array[Vector2] = [Vector2(-4.4, -5.0), Vector2(4.4, -5.0),
		Vector2(-6.6, 5.3), Vector2(0.0, 5.3), Vector2(6.6, 5.3)]
## Začíná se na dolním chodníku, uprostřed obrazovky je při odpočtu nápis.
const START := Vector2(5.0, 3.4)
## Zaprasené prádlo se po téhle době vymění za čisté.
const WASH := 6.0
## Posledních pár vteřin je dopravní špička.
const RUSH := 10.0
const SPLAT_SECONDS := 1.2

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS, READY)
var _scores: Array[int] = _rounds.scores
var _time := 0.0
var _birds: Array[Vector2] = [Vector2(-START.x, START.y), START]
var _speed: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _stick: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _load: Array[float] = [LOAD, LOAD]
var _bumps := 0
var _targets: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _splats: Array[Dictionary] = []
var _next_id := 0
var _car_in := 0.0
var _walker_in := 0.0
## Kdy do pruhu a proudu naposledy někdo vjel.
var _road_used: Array[float] = [-9.0, -9.0]
var _walk_used: Array[float] = [-9.0, -9.0, -9.0, -9.0]
var _gold_at := 0.0
## Kam jede spodní pruh. V každé hře je to jinak, protože hráč na začátku pruhu má o chlup lepší cíle.
var _flow := 1.0


func info() -> Dictionary:
	return {id = "nalet", title = "Holubí nálet", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Náklad padá ve směru letu. Chodec je za 3, auto za 2, prádlo za 1 a kabriolet za 5."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_flow = 1.0 if rng.randf() < 0.5 else -1.0
	_gold_at = READY + rng.randf_range(11.0, 22.0)
	for at in LINES:
		_add("pradlo", at, Vector2.ZERO)
	var walks := shuffled(range(WALKS.size()), rng)
	for i in 3:
		_add_car(rng.randi() % 2, (i - 1) * 6.0 + rng.randf_range(-1.2, 1.2))
		_add_walker(walks[i], rng.randf_range(-8.0, 8.0))


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_stick[player] = direction(data)
	if data.get("drop") is bool and data.drop and _rounds.playing() and _load[player] >= 1.0:
		_load[player] -= 1.0
		# Náklad letí dál ve směru letu, takže se musí mířit napřed.
		_drops.append({id = _id(), owner = player, from = _birds[player],
				to = _birds[player] + _speed[player] * FLIGHT, t = 0.0})


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	_rounds.tick(delta)
	if _rounds.phase == "ukaz" or _rounds.phase == "konec":
		return
	_time += delta
	_move_targets(delta)
	if not _rounds.playing():
		return
	for p in 2:
		_speed[p] = _speed[p].move_toward(_stick[p] * SPEED, delta * 24.0)
		_birds[p] = (_birds[p] + _speed[p] * delta).clamp(-HALF, HALF)
		_load[p] = minf(LOAD, _load[p] + delta / RELOAD * (1.0 + handicap[p]))
	_push_apart()
	for d in _drops:
		d.t += delta / FLIGHT
		if d.t >= 1.0:
			_land(d)
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.t < 1.0)
	for s in _splats:
		s.age += delta
	_splats = _splats.filter(func(s: Dictionary) -> bool: return s.age < SPLAT_SECONDS)


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	if who == PC:
		v.merge({birds = _birds.duplicate(), speed = _speed.duplicate(), load = _load.map(_whole), bumps = _bumps,
				drops = _drops, targets = _targets, splats = _splats})
	else:
		v.load = _whole(_load[who])
		v.charge = 1.0 if _load[who] >= 1.0 else _load[who]
	return v


func result() -> Dictionary:
	return _rounds.result()


func _whole(amount: float) -> int:
	return floori(amount + 0.001)


## Holubi se ve vzduchu odstrčí. Kdo letí rychleji, soupeři pokazí mušku.
func _push_apart() -> void:
	var gap := _birds[1] - _birds[0]
	var depth := BIRD * 2.0 - gap.length()
	if depth <= 0.0:
		return
	var way := gap.normalized() if gap.length() > 0.01 else Vector2.RIGHT
	var closing := (_speed[0] - _speed[1]).dot(way)
	_birds[0] = (_birds[0] - way * depth / 2.0).clamp(-HALF, HALF)
	_birds[1] = (_birds[1] + way * depth / 2.0).clamp(-HALF, HALF)
	if closing > 0.0:
		var share := closing / 2.0
		_speed[0] -= way * (share + minf(closing, BUMP))
		_speed[1] += way * (share + minf(closing, BUMP))
	if closing > 2.0:
		_bumps += 1


## Jeden náklad zasáhne nejvýš jeden čistý cíl, ten nejbližší.
func _land(drop: Dictionary) -> void:
	var best: Dictionary = {}
	for t in _targets:
		var d: float = t.at.distance_to(drop.to)
		if t.dirty < 0 and d <= KINDS[t.kind][1] and (best.is_empty() or d < best.at.distance_to(drop.to)):
			best = t
	var points := 0
	if not best.is_empty():
		points = KINDS[best.kind][0]
		best.dirty = drop.owner
		best.since = _time
		_rounds.add(drop.owner, points)
	_splats.append({id = drop.id, at = drop.to, owner = drop.owner, points = points, age = 0.0,
			target = best.get("id", -1)})


func _move_targets(delta: float) -> void:
	for t in _targets:
		t.at += t.move * delta
		if t.kind == "pradlo" and t.dirty >= 0 and _time - t.since > WASH:
			t.dirty = -1
	_targets = _targets.filter(func(t: Dictionary) -> bool: return absf(t.at.x) < HALF.x + 2.0)
	var rush := _rounds.playing() and _rounds.played() > SECONDS - RUSH
	_car_in -= delta
	if _car_in <= 0.0:
		_car_in = rng.randf_range(0.7, 1.1) if rush else rng.randf_range(1.1, 2.0)
		_add_car(_free(_road_used, 1.1))
	_walker_in -= delta
	if _walker_in <= 0.0:
		_walker_in = rng.randf_range(1.0, 1.6) if rush else rng.randf_range(1.6, 2.8)
		_add_walker(_free(_walk_used, 1.3))
	if _time >= _gold_at:
		_gold_at = INF
		# Strana je náhodná, jinak by k němu měl jeden z hráčů pokaždé blíž.
		var way := 1.0 if rng.randf() < 0.5 else -1.0
		_add("kabriolet", Vector2(-way * (HALF.x + 1.9), 0), Vector2(way * GOLD_SPEED, 0))


## Náhodný pruh, do kterého už zase jde vjet. Když jsou plné všechny, ten nejdéle volný.
func _free(used: Array[float], pause: float) -> int:
	var free := range(used.size()).filter(func(i: int) -> bool: return _time - used[i] >= pause)
	return used.find(used.min()) if free.is_empty() else free[rng.randi() % free.size()]


## Bez zadaného místa přijede z kraje. V každém pruhu se jezdí jedním směrem.
func _add_car(road: int, x := INF) -> void:
	var way := _flow * (-1.0 if road == 0 else 1.0)
	if x == INF:
		_road_used[road] = _time
	_add("auto", Vector2(x if x < INF else -way * (HALF.x + 1.9), ROADS[road]), Vector2(way * CAR_SPEED, 0))


func _add_walker(walk: int, x := INF) -> void:
	var speed: float = WALKS[walk][1] * _flow
	if x == INF:
		_walk_used[walk] = _time
	_add("chodec", Vector2(x if x < INF else -signf(speed) * (HALF.x + 1.9), WALKS[walk][0]), Vector2(speed, 0))


func _add(kind: String, at: Vector2, move: Vector2) -> void:
	_targets.append({id = _id(), kind = kind, at = at, move = move, dirty = -1})


func _id() -> int:
	_next_id += 1
	return _next_id
