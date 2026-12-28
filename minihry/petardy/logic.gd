extends Minigame
## Petardy: sklepní kóje, bedny a rány do kříže. Kdo přijde o tři životy, končí.
## Vlastní petarda bolí stejně jako cizí.

const Cellar := preload("res://minihry/petardy/cellar.gd")
const Walker := preload("res://minihry/petardy/walker.gd")

const LIVES := 3
const SECONDS := 75.0
const SHOW_SECONDS := 3.4
const STEP := 1.0 / 60.0

const FUSE := 2.0
const FIRE_SECONDS := 0.42
## Petarda zasažená plamenem bouchne o chvilku později, ať je řetěz vidět.
const CHAIN := 0.09
## Jak blízko středu hořícího políčka plamen zasáhne.
const BURN := 0.42

const SPEED := 3.3
const BOOTS := 0.55
## Nejvyšší hodnoty: petard naráz, dosah, páry bot.
const MOST := {petarda = 4, dosah = 6, boty = 3}

const STUN := 0.8
const SAFE := 2.4

const COLLAPSE_FROM := 45.0
const COLLAPSE_EVERY := 0.66
const WARNING := 1.5

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _cellar: Cellar
var _walkers: Array[Walker] = [Walker.new(), Walker.new()]
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _kit: Array[Dictionary] = [{petarda = 1, dosah = 3, boty = 0}, {petarda = 1, dosah = 3, boty = 0}]
var _stun: Array[float] = [0.0, 0.0]
var _safe: Array[float] = [0.0, 0.0]
## Políčko → {left, reach, owner}.
var _bombs := {}
## Hořící políčko → {left, way}.
var _fire := {}
## Odkryté věci: políčko → druh.
var _drops := {}
## Políčko → za kolik dopadne trubka.
var _falling := {}
var _collapse: Array[Vector2i] = []
var _collapsed := 0
var _rest := 0.0
## Počítadla pro scénu a telefon.
var _hits: Array[int] = [0, 0]
var _found: Array[int] = [0, 0]
var _booms := 0


func info() -> Dictionary:
	return {id = "petardy", title = "Petardy", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Tlačítko položí petardu. Bouchne do kříže a rozbije bedny. Tři zásahy a je konec, i od vlastní."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_cellar = Cellar.new(rng)
	_collapse = _cellar.collapse()
	# Body jsou životy, vyhrává, komu jich zbude víc.
	_rounds.scores = [LIVES, LIVES]
	for p in 2:
		_walkers[p].pos = Vector2(Cellar.start(p))
		_walkers[p].facing = Vector2.RIGHT if p == 0 else Vector2.LEFT


## Joystick {x, y}, položení {put = true}.
func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var put: Variant = data.get("put")
	if put is bool and put and _rounds.playing() and _stun[player] <= 0.0:
		_put(player)


func _put(player: int) -> void:
	var cell := _walkers[player].cell()
	if _bombs.has(cell) or _cellar.at(cell) != Cellar.FLOOR or _lit(player).size() >= _kit[player].petarda:
		return
	_bombs[cell] = {left = FUSE, reach = _kit[player].dosah, owner = player}


## Zapálené petardy hráče.
func _lit(player: int) -> Array:
	return _bombs.values().filter(func(b: Dictionary) -> bool: return b.owner == player)


func tick(delta: float) -> void:
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_advance()


func _advance() -> void:
	_rounds.tick(STEP)
	if not _rounds.playing():
		# Po konci už nic nebouchne, jen dohoří plameny.
		_falling.clear()
		_burn_out()
		for w in _walkers:
			w.vel = Vector2.ZERO
		return
	for p in 2:
		_stun[p] = maxf(0.0, _stun[p] - STEP)
		_safe[p] = maxf(0.0, _safe[p] - STEP)
		var speed: float = (SPEED + BOOTS * _kit[p].boty) * (1.0 + handicap[p])
		_walkers[p].walk(_way[p] if _stun[p] <= 0.0 else Vector2.ZERO, speed, STEP, _open)
	_pick_up()
	_burn_out()
	_blow_up()
	_drop_pipes()
	var burned := [_in_fire(0), _in_fire(1)]
	for p in 2:
		if burned[p]:
			_hurt(p)
	if _rounds.scores.has(0):
		_rounds.finish()


func _open(cell: Vector2i) -> bool:
	return _cellar.at(cell) == Cellar.FLOOR and not _bombs.has(cell)


func _pick_up() -> void:
	var taken := []
	for p in 2:
		var cell := _walkers[p].cell()
		if _drops.has(cell):
			var kind: String = _drops[cell]
			_kit[p][kind] = mini(MOST[kind], _kit[p][kind] + 1)
			_found[p] += 1
			taken.append(cell)
	for cell: Vector2i in taken:
		_drops.erase(cell)


func _burn_out() -> void:
	for cell: Vector2i in _fire.keys():
		_fire[cell].left -= STEP
		if _fire[cell].left <= 0.0:
			_fire.erase(cell)


func _blow_up() -> void:
	var now: Array[Vector2i] = []
	for cell: Vector2i in _bombs:
		_bombs[cell].left -= STEP
		if _bombs[cell].left <= 0.0:
			now.append(cell)
	_explode(now)


## Rány ze stejného okamžiku se počítají proti stejným bednám, na pořadí nezáleží.
func _explode(cells: Array[Vector2i]) -> void:
	var broken := {}
	for cell in cells:
		var bomb: Dictionary = _bombs[cell]
		_bombs.erase(cell)
		_booms += 1
		var flames := _cellar.blast(cell, bomb.reach)
		for c: Vector2i in flames:
			if not _fire.has(c) or flames[c] == Vector2i.ZERO or _fire[c].left < FIRE_SECONDS:
				_fire[c] = {left = FIRE_SECONDS, way = flames[c]}
			if _bombs.has(c):
				_bombs[c].left = minf(_bombs[c].left, CHAIN)
			if _cellar.at(c) == Cellar.CRATE:
				broken[c] = true
	for c: Vector2i in broken:
		_cellar.set_at(c, Cellar.FLOOR)
		if _cellar.loot.has(c):
			_drops[c] = _cellar.loot[c]
			_cellar.loot.erase(c)


func _in_fire(player: int) -> bool:
	var pos := _walkers[player].pos
	var cell := _walkers[player].cell()
	return _fire.has(cell) and maxf(absf(pos.x - cell.x), absf(pos.y - cell.y)) < BURN


func _hurt(player: int) -> void:
	if _safe[player] > 0.0:
		return
	_safe[player] = SAFE
	_stun[player] = STUN
	_hits[player] += 1
	_rounds.add(player, -1)


# --- Trubky ze stropu ---

func _drop_pipes() -> void:
	while _collapsed < _collapse.size() and _rounds.played() >= COLLAPSE_FROM + _collapsed * COLLAPSE_EVERY:
		_falling[_collapse[_collapsed]] = WARNING
		_falling[Cellar.mirror(_collapse[_collapsed])] = WARNING
		_collapsed += 1
	var landed: Array[Vector2i] = []
	for cell: Vector2i in _falling:
		_falling[cell] -= STEP
		if _falling[cell] <= 0.0:
			landed.append(cell)
	var set_off: Array[Vector2i] = []
	for cell in landed:
		_falling.erase(cell)
		_drops.erase(cell)
		_cellar.loot.erase(cell)
		if _bombs.has(cell):
			set_off.append(cell)
	_explode(set_off)
	for cell in landed:
		_cellar.set_at(cell, Cellar.PIPE)
		_fire.erase(cell)
	for p in 2:
		if _cellar.at(_walkers[p].cell()) == Cellar.PIPE:
			_hurt(p)
			_walkers[p].pos = Vector2(_refuge(_walkers[p].pos))


## Nejbližší volné místo, při stejné vzdálenosti blíž ke středu sklepa.
func _refuge(from: Vector2) -> Vector2i:
	var middle := Vector2(Cellar.SIZE - Vector2i.ONE) / 2.0
	var best := Vector2i(middle)
	var least := INF
	for y in Cellar.SIZE.y:
		for x in Cellar.SIZE.x:
			var c := Vector2i(x, y)
			if not _open(c) or _fire.has(c) or _falling.has(c):
				continue
			var far := from.distance_to(c) + middle.distance_to(c) * 0.01
			if far < least:
				least = far
				best = c
	return best


# --- Pohledy ---

## Ohrožená políčka a za kolik tam bouchne, i s řetězem.
func _danger() -> Dictionary:
	var times := {}
	var flames := {}
	for cell: Vector2i in _bombs:
		times[cell] = _bombs[cell].left
		flames[cell] = _cellar.blast(cell, _bombs[cell].reach)
	for i in _bombs.size():
		for a: Vector2i in _bombs:
			for b: Vector2i in _bombs:
				if a != b and flames[a].has(b):
					times[b] = minf(times[b], times[a] + CHAIN)
	var out := {}
	for cell: Vector2i in _bombs:
		for c: Vector2i in flames[cell]:
			out[c] = minf(out.get(c, INF), times[cell])
	return out


## Jak daleko je další petarda do ruky, 1 = hned.
func _charge(player: int) -> float:
	var lit := _lit(player)
	if lit.size() < _kit[player].petarda:
		return 1.0
	return 1.0 - float(lit.map(func(b: Dictionary) -> float: return b.left).min()) / FUSE


func view_for(who: int) -> Dictionary:
	var v := _rounds.view().merged({need = LIVES, hits = _hits.duplicate(), found = _found.duplicate(),
			kit = _kit.duplicate(true)}, true)
	if who != PC:
		v.charge = _charge(who)
		return v
	v.tiles = _cellar.tiles()
	v.pos = _walkers.map(func(w: Walker) -> Vector2: return w.pos + w.vel * _rest)
	v.vel = _walkers.map(func(w: Walker) -> Vector2: return w.vel)
	v.facing = _walkers.map(func(w: Walker) -> Vector2: return w.facing)
	v.stun = _stun.map(func(s: float) -> bool: return s > 0.0)
	v.safe = _safe.map(func(s: float) -> bool: return s > 0.0)
	v.bombs = _bombs.duplicate(true)
	v.fire = _fire.duplicate(true)
	v.drops = _drops.duplicate()
	v.falling = _falling.duplicate()
	v.danger = _danger() if _rounds.playing() else {}
	v.booms = _booms
	return v


func result() -> Dictionary:
	return _rounds.result()
