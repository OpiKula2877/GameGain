extends Minigame
## Blesky: aréna z dlaždic v oblacích. Dlaždice zčervená, za chvíli do ní uhodí a je pryč. Kdo
## propadne, prohrál kolo. Dvě kola ze tří.
##
## Vstup: {x, y} joystick, {ram = true} ráz: výpad, který odstrčí soupeře a přeskočí jednu mezeru.
## Pohled: Rounds.view(), charge (nabití rázu 0 až 1), down. PC navíc pos, facing, speed, air, tiles
## (dlaždice v pořadí BlastTiles.CELLS: 1 stojí, 0 je pryč, mezi tím zbývá do úderu), strikes, bolt, rams, hits, hit_at.

const SECONDS := 34.0
const RADIUS := 0.42
const PUSH := 17.0
const DRAG := 4.6
const RAM_SPEED := 8.5
const RAM_SECONDS := 0.36
const RAM_PAUSE := 1.7
const RAM_KICK := 7.5
## Od zčervenání po úder.
const WARN := 1.15
## Rozestup salv a kolik dlaždic v nich padá, na začátku a na konci kola.
const EVERY := [1.35, 0.7]
const SALVO := [1.6, 4.2]

var _rounds := Rounds.new(2, 3, SECONDS, 2.6)
var _arena: Arena
var _bodies: Array[Arena.Body] = []
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var _air: Array[float] = [0.0, 0.0]
var _pause: Array[float] = [0.0, 0.0]
var _down: Array[bool] = [false, false]
var _tiles := PackedFloat32Array()
var _next := 0.0
var _strikes := 0
var _bolt := 0
var _rams: Array[int] = [0, 0]
var _hits := 0
var _hit_at := Vector2.ZERO


func info() -> Dictionary:
	return {id = "blesky", title = "Blesky", kind = "duel", maps = ["valhala"], controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Červená dlaždice za chvíli zmizí. Ráz strká soupeře a přeskočí díru. Vyhrává, kdo nepropadne."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_place()


func _place() -> void:
	_arena = Arena.circle(99.0)
	_arena.bounce = 0.7
	_bodies.clear()
	for p in 2:
		var b := _arena.add(Vector2(-3.4 if p == 0 else 3.4, 0), RADIUS)
		b.drag = DRAG
		_bodies.append(b)
	_facing = [Vector2.RIGHT, Vector2.LEFT]
	_air = [0.0, 0.0]
	_pause = [0.0, 0.0]
	_down = [false, false]
	_tiles.resize(BlastTiles.CELLS.size())
	_tiles.fill(1.0)
	_next = 0.6


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var ram: Variant = data.get("ram")
	if ram is bool and ram and _rounds.playing() and _pause[player] <= 0.0 and not _down[player]:
		var way := _way[player].normalized() if _way[player].length() > 0.1 else _facing[player]
		_facing[player] = way
		_bodies[player].vel = way * RAM_SPEED * (1.0 + handicap[player])
		_air[player] = RAM_SECONDS
		_pause[player] = RAM_PAUSE
		_rams[player] += 1


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	if _rounds.tick(delta) == "kolo":
		_place()
	if not _rounds.playing():
		return
	for p in 2:
		_pause[p] = maxf(0.0, _pause[p] - delta)
		_air[p] = maxf(0.0, _air[p] - delta)
		_bodies[p].push = _way[p] * PUSH * (1.0 + handicap[p])
		if _way[p].length() > 0.1:
			_facing[p] = _way[p].normalized()
	for hit: Dictionary in _arena.tick(delta):
		if hit.b != null:
			_bump()
	_storm(delta)
	_fall()


## Kdo je zrovna v rázu, posílá druhého pořádně dál.
func _bump() -> void:
	_hits += 1
	_hit_at = (_bodies[0].pos + _bodies[1].pos) / 2.0
	var way := (_bodies[1].pos - _bodies[0].pos).normalized()
	if _air[0] > 0.0:
		_bodies[1].vel += way * RAM_KICK * (1.0 + handicap[0])
	if _air[1] > 0.0:
		_bodies[0].vel -= way * RAM_KICK * (1.0 + handicap[1])


func _storm(delta: float) -> void:
	for i in _tiles.size():
		if _tiles[i] > 0.0 and _tiles[i] < 1.0:
			_tiles[i] = maxf(0.0, _tiles[i] - delta / WARN)
			if _tiles[i] <= 0.0:
				_strikes += 1
				_bolt = i
	_next -= delta
	if _next > 0.0:
		return
	var t := clampf(_rounds.played() / SECONDS, 0.0, 1.0)
	_next += lerpf(EVERY[0], EVERY[1], t)
	var amount := lerpf(SALVO[0], SALVO[1], t)
	for i in int(amount) + int(rng.randf() < fmod(amount, 1.0)):
		_aim(i == 0)


## První rána salvy jde pod někoho, ostatní kamkoli.
func _aim(at_someone: bool) -> void:
	var standing := range(_tiles.size()).filter(func(k: int) -> bool: return _tiles[k] >= 1.0)
	if standing.is_empty():
		return
	var pick: int = standing[rng.randi() % standing.size()]
	if at_someone:
		var under := BlastTiles.at(_bodies[rng.randi() % 2].pos)
		if under in standing:
			pick = under
	# Rány jedné salvy nepadají ve stejném snímku, scéna by ukázala jen poslední.
	_tiles[pick] = 1.0 - rng.randf_range(0.001, 0.15)


func _fall() -> void:
	for p in 2:
		if _air[p] <= 0.0 and not BlastTiles.holds(_tiles, _bodies[p].pos):
			_down[p] = true
	if _down[0] or _down[1]:
		_rounds.win(-1 if _down[0] and _down[1] else int(_down[0]))


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.charge = _pause.map(func(s: float) -> float: return 1.0 - s / RAM_PAUSE)
	v.down = _down.duplicate()
	if who != PC:
		return v
	v.pos = _bodies.map(func(b: Arena.Body) -> Vector2: return _arena.shown(b))
	v.facing = _facing.duplicate()
	v.speed = _bodies.map(func(b: Arena.Body) -> float: return b.vel.length())
	v.air = _air.duplicate()
	v.tiles = _tiles.duplicate()
	v.strikes = _strikes
	v.bolt = _bolt
	v.rams = _rams.duplicate()
	v.hits = _hits
	v.hit_at = _hit_at
	return v


func result() -> Dictionary:
	return _rounds.result()
