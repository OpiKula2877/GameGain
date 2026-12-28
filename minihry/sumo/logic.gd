extends Minigame
## Sumo na gauči: strkání na obřím houpacím gauči. Dvakrát shodit ze tří kol.
## Gauč se kloní pod tím, kdo na něm kde stojí, a ke konci kola se rozhoupe sám.

const NEED := 2
const ROUNDS := 3
const SECONDS := 15.0
const SHOW_SECONDS := 2.6

## Sedák od okraje k okraji, vzadu je opěradlo.
const SEAT := Vector2(7.0, 3.4)
const RADIUS := 0.55
const START := 1.7
const PUSH := 21.0
const DRAG := 4.8

const RAM_SPEED := 6.5
const RAM_SECONDS := 0.28
const RAM_REST := 1.6
## Rychlost, kterou ráz přidá soupeři.
const RAM_BLOW := 5.2
## Po rázu se chvíli špatně drží rovnováha.
const DAZE := 0.4

## Jak silně kloní gauč váha hráčů a jak rychle z něj sjíždějí.
const WEIGHT := 0.55
const SLIDE := 15.0
## Kdy se gauč začne houpat sám.
const WILD_FROM := 6.0

var _rounds := Rounds.new(NEED, ROUNDS, SECONDS, SHOW_SECONDS)
var _arena: Arena
var _bodies: Array[Arena.Body] = []
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var _ramming: Array[float] = [0.0, 0.0]
var _rest: Array[float] = [0.0, 0.0]
var _daze: Array[float] = [0.0, 0.0]
var _out: Array[bool] = [false, false]
## Počítadla, podle kterých scéna a telefon poznají nový ráz a náraz.
var _rams: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _bumps := 0
var _tilt := 0.0
var _tilt_speed := 0.0
var _wild_side := 1.0


func info() -> Dictionary:
	return {id = "sumo", title = "Sumo na gauči", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Vystrkej soupeře z gauče. Tlačítko je ráz ramenem. Dvakrát dole znamená dole."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_place()


func _place() -> void:
	_arena = Arena.rect(SEAT)
	_arena.solid = ["nahore"]
	_arena.bounce = 0.7
	_bodies.clear()
	for p in 2:
		var b := _arena.add(Vector2(START * (-1.0 if p == 0 else 1.0), 0), RADIUS)
		b.drag = DRAG
		_bodies.append(b)
		_facing[p] = Vector2.RIGHT if p == 0 else Vector2.LEFT
		_ramming[p] = 0.0
		_rest[p] = 0.0
		_daze[p] = 0.0
		_out[p] = false
	_tilt = 0.0
	_tilt_speed = 0.0
	_wild_side = 1.0 if rng.randf() < 0.5 else -1.0


## Joystick {x, y}, ráz {ram = true}. Směr platí i mimo hru, prst může na joysticku zůstat přes kola.
func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var ram: Variant = data.get("ram")
	if ram is bool and ram and _rounds.playing() and _rest[player] <= 0.0 and _daze[player] <= 0.0:
		_rest[player] = RAM_REST
		_ramming[player] = RAM_SECONDS
		_rams[player] += 1
		_bodies[player].vel += _facing[player] * RAM_SPEED


func tick(delta: float) -> void:
	# Simulace se nikdy neposune o víc než desetinu sekundy, jinak by pád dvou hráčů splynul v jeden.
	while delta > 0.0:
		_advance(minf(delta, 0.1))
		delta -= 0.1


func _advance(delta: float) -> void:
	if _rounds.tick(delta) == "kolo":
		_place()
	if not _rounds.playing():
		return
	_rock(delta)
	for p in 2:
		_rest[p] = maxf(0.0, _rest[p] - delta)
		_ramming[p] = maxf(0.0, _ramming[p] - delta)
		_daze[p] = maxf(0.0, _daze[p] - delta)
		if _way[p] != Vector2.ZERO:
			_facing[p] = _way[p].normalized()
		var strength := 0.25 if _daze[p] > 0.0 else 1.0
		_bodies[p].push = _way[p] * PUSH * strength + Vector2(_tilt * SLIDE, 0)
	for hit: Dictionary in _arena.tick(delta):
		if hit.b != null:
			_clash()
	for p in 2:
		_out[p] = _arena.is_out(_bodies[p])
	if _out.has(true):
		_rounds.win(-1 if _out == [true, true] else _out.find(false))


## Houpačka: váha hráčů proti pružině, po chvíli navíc vlastní rozhoupání.
func _rock(delta: float) -> void:
	var load := (_bodies[0].pos.x + _bodies[1].pos.x) / SEAT.x * WEIGHT
	var late := maxf(0.0, _rounds.played() - WILD_FROM)
	var wild := sin(late * 2.3) * minf(late * 0.11, 0.75) * _wild_side
	_tilt_speed += ((load + wild - _tilt) * 26.0 - _tilt_speed * 5.0) * delta
	_tilt = clampf(_tilt + _tilt_speed * delta, -1.0, 1.0)


func _clash() -> void:
	_bumps += 1
	var way := (_bodies[1].pos - _bodies[0].pos).normalized()
	for p in 2:
		var other := 1 - p
		if _ramming[p] <= 0.0:
			continue
		_ramming[p] = 0.0
		_hits[other] += 1
		_daze[other] = DAZE
		_bodies[other].vel += way * (1.0 if p == 0 else -1.0) * RAM_BLOW * (1.0 + handicap[p]) / (1.0 + handicap[other])


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.out = _out.duplicate()
	v.hits = _hits.duplicate()
	if who != PC:
		v.charge = _rest.map(func(r: float) -> float: return 1.0 - r / RAM_REST)
		return v
	v.pos = _bodies.map(_arena.shown)
	v.vel = _bodies.map(func(b: Arena.Body) -> Vector2: return b.vel)
	v.facing = _facing.duplicate()
	v.rams = _rams.duplicate()
	v.ramming = _ramming.map(func(r: float) -> bool: return r > 0.0)
	v.bumps = _bumps
	v.tilt = _tilt
	return v


func result() -> Dictionary:
	return _rounds.result()
