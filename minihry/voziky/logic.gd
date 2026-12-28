extends Minigame
## Vozíky: po parkovišti hypermarketu se sbírají mince do nákupních vozíků. Náraz je z košíku vysype,
## nápor tlačítkem jich vyklepne víc, ale do zdi stojí minci toho, kdo ho přepálil.
##
## Vstup: {x, y} páka, {push = true} nápor. Telefon dostane základ z Rounds, charge a počítadla.

const SECONDS := 40.0
const SHOW_SECONDS := 4.0
const STEP := 1.0 / 60.0

const FIELD := Vector2(15.4, 8.6)
const RADIUS := 0.75
const START := 5.6
const DRAG := 1.9
const RUN := 5.4
## Boční tření koleček. Malé, vozík se v zatáčce smýká.
const SKID := 3.0
const TURN := 5.5

const BURST := 5.6
const BURST_SECONDS := 0.4
const BURST_REST := 2.2

const POSTS: Array[Vector2] = [Vector2(-3.4, -1.9), Vector2(3.4, -1.9), Vector2(-3.4, 1.9), Vector2(3.4, 1.9)]
const POST_RADIUS := 0.4

## Jak rychle musí soupeř jet, aby něco vypadlo, a kolik toho vypadne.
const RAM := 3.0
const SPILL := 2
const SPILL_BURST := 4
const SPILL_CAR := 5
## Náraz do pevné věci, který stojí minci.
const CRASH := 6.1
const SAFE := 1.1
const DAZE := 0.45

var coins: VozikyCoins
var car: VozikyCar
var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _arena: Arena
var _carts: Array[Arena.Body] = []
var _heading: Array[float] = [0.0, PI]
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _burst: Array[float] = [0.0, 0.0]
var _rest: Array[float] = [0.0, 0.0]
var _safe: Array[float] = [0.0, 0.0]
var _daze: Array[float] = [0.0, 0.0]
var _late := 0.0
## Počítadla pro scénu a telefon.
var _bursts: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _bumps := 0


func info() -> Dictionary:
	return {id = "voziky", title = "Vozíky", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Sbírej mince do vozíku. Narazíš do soupeře, vysype se. Nápor vyklepne víc, ale pozor na zdi a auto."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_arena = Arena.rect(FIELD, true)
	_arena.bounce = 0.55
	for p in 2:
		var cart := _arena.add(Vector2(-START if p == 0 else START, 0), RADIUS)
		cart.drag = DRAG
		_carts.append(cart)
	for at in POSTS:
		_arena.add(at, POST_RADIUS).fixed = true
	coins = VozikyCoins.new(rng, FIELD, POSTS, Vector2(START, 0))
	car = VozikyCar.new(rng)


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var push: Variant = data.get("push")
	if push is bool and push and _rounds.playing() and _rest[player] <= 0.0 and _daze[player] <= 0.0:
		_rest[player] = BURST_REST
		_burst[player] = BURST_SECONDS
		_bursts[player] += 1
		_carts[player].vel += Vector2.from_angle(_heading[player]) * BURST * (1.0 + handicap[player])


func tick(delta: float) -> void:
	_late += delta
	while _late >= STEP:
		_late -= STEP
		_advance()


func _advance() -> void:
	_rounds.tick(STEP)
	if not _rounds.playing():
		for c in _carts:
			c.push = Vector2.ZERO
			c.vel = Vector2.ZERO
		# Auto nesmí po konci zůstat stát uprostřed vyhlášení.
		if car.driving:
			car.tick(STEP)
		return
	coins.tick(STEP)
	car.tick(STEP)
	for p in 2:
		_steer(p)
	var before: Array[Vector2] = [_carts[0].vel, _carts[1].vel]
	for hit: Dictionary in _arena.tick(STEP):
		if hit.b != null and not hit.b.fixed:
			_clash(before)
		else:
			_crash(_carts.find(hit.a), hit)
	for p in 2:
		if car.hits(_carts[p].pos, RADIUS):
			_run_over(p)
	_collect()


func _steer(p: int) -> void:
	for timer: Array[float] in [_burst, _rest, _safe, _daze]:
		timer[p] = maxf(0.0, timer[p] - STEP)
	var cart := _carts[p]
	var way := _way[p] if _daze[p] <= 0.0 else Vector2.ZERO
	if way != Vector2.ZERO:
		_heading[p] = rotate_toward(_heading[p], way.angle(), TURN * STEP)
	var ahead := Vector2.from_angle(_heading[p])
	# Couvat vozík neumí, při otočce napřed zpomalí.
	var power := way.length() * clampf(0.35 + 0.65 * ahead.dot(way.normalized()), 0.0, 1.0)
	cart.push = ahead * power * RUN * DRAG * (1.0 + handicap[p])
	var aside := cart.vel - ahead * cart.vel.dot(ahead)
	cart.vel -= aside * (1.0 - exp(-SKID * STEP))


## Sype ten, do koho soupeř opravdu vrazil. Čelní srážka stojí oba.
func _clash(before: Array[Vector2]) -> void:
	_bumps += 1
	var between := (_carts[1].pos - _carts[0].pos).normalized()
	for p in 2:
		var from := between if p == 1 else -between
		if before[1 - p].dot(from) >= RAM:
			_spill(p, SPILL_BURST if _burst[1 - p] > 0.0 else SPILL, from)


func _crash(p: int, hit: Dictionary) -> void:
	_bumps += 1
	if hit.power >= CRASH:
		var back: Vector2 = _carts[p].vel.normalized() if _carts[p].vel.length() > 0.1 else -_carts[p].pos.normalized()
		_spill(p, 1, back)


func _run_over(p: int) -> void:
	if _safe[p] > 0.0:
		return
	var aside := 1.0 if _carts[p].pos.x > 0.0 or (_carts[p].pos.x == 0.0 and rng.randf() < 0.5) else -1.0
	_carts[p].vel = Vector2(aside * 7.0, car.way * 4.0)
	_spill(p, SPILL_CAR, Vector2(aside, car.way))


func _spill(p: int, count: int, way: Vector2) -> void:
	if _safe[p] > 0.0:
		return
	_safe[p] = SAFE
	_daze[p] = DAZE
	_hits[p] += 1
	count = mini(count, _rounds.scores[p])
	_rounds.add(p, -count)
	coins.scatter(_carts[p].pos, way, count)


## Minci bere bližší vozík, při stejné vzdálenosti rozhodne los.
func _collect() -> void:
	for id: int in coins.lying.keys():
		var c: Dictionary = coins.lying[id]
		if c.fly > 0.0:
			continue
		var gap := [_carts[0].pos.distance_to(c.pos), _carts[1].pos.distance_to(c.pos)]
		var p := rng.randi() % 2 if absf(gap[0] - gap[1]) < 0.02 else int(gap[1] < gap[0])
		if gap[p] < RADIUS + VozikyCoins.RADIUS and _rounds.playing():
			_rounds.add(p, c.worth)
			coins.lying.erase(id)


func view_for(who: int) -> Dictionary:
	var v := _rounds.view().merged({hits = _hits.duplicate()})
	if who != PC:
		v.charge = 1.0 - _rest[who] / BURST_REST
		v.dazed = _daze[who] > 0.0
		return v
	v.merge({pos = [_arena.shown(_carts[0]), _arena.shown(_carts[1])], vel = [_carts[0].vel, _carts[1].vel], heading = _heading.duplicate(),
			burst = [_burst[0] > 0.0, _burst[1] > 0.0], dazed = [_daze[0] > 0.0, _daze[1] > 0.0], bursts = _bursts.duplicate(),
			bumps = _bumps, coins = coins.lying.duplicate(true),
			car = {driving = car.driving, y = car.y, way = car.way, warning = car.warning() if _rounds.playing() else 0.0}})
	return v


func result() -> Dictionary:
	return _rounds.result()
