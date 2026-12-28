extends Minigame
## UFO a krávy: dva talíře kradou dobytek z noční louky. Podržený paprsek krávu zvedne, naložená loď
## je líná a tvrdší náraz z ní krávu vyklepne.

const Herd := preload("res://minihry/ufo/herd.gd")
const Farmer := preload("res://minihry/ufo/farmer.gd")

const SECONDS := 45.0
const SHOW_SECONDS := 3.4
const STEP := 1.0 / 60.0

const FIELD := Vector2(15.0, 8.6)
const RADIUS := 0.75
const PUSH := 15.0
const DRAG := 2.1
## S paprskem loď brzdí a jen popojíždí.
const HOVER_PUSH := 0.42
const HOVER_DRAG := 3.6
## Jaký díl tahu zbude s krávou a s vykrmenou krávou.
const LOADED := 0.56
const LOADED_FAT := 0.4

## Přistávací plocha a štít, který k ní nepustí soupeře.
const PAD := 1.15
const SHIELD := 1.9

const BEAM := 0.9
const LIFT := 1.1
const LIFT_FAT := 1.6
## Rychleji letící loď krávu nezvedá, jen drží.
const STEADY := 1.3
const PULL := 0.8

## Rychlost proti soupeři, která mu krávu vyklepne.
const RAM := 2.4
const DAZE := 0.5
const STUN := 1.1
const THROW := 5.5

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _arena: Arena
var _ships: Array[Arena.Body] = []
var _herd: Herd
var _farmer: Farmer
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _held: Array[bool] = [false, false]
## Zvedaná kráva a jak vysoko už je, 0 až 1.
var _lifting: Array[int] = [-1, -1]
var _lift: Array[float] = [0.0, 0.0]
## Naložená kráva {fat}, prázdný slovník = nic.
var _cargo: Array[Dictionary] = [{}, {}]
var _stun: Array[float] = [0.0, 0.0]
var _rest := 0.0
## Počítadla pro scénu a telefon.
var _lost: Array[int] = [0, 0]
var _stabbed: Array[int] = [0, 0]
var _loaded: Array[int] = [0, 0]
var _bumps := 0


func info() -> Dictionary:
	return {id = "ufo", title = "UFO a krávy", kind = "duel", controls = ["joystick", "podrzeni"], landscape = true,
			rules = "Drž paprsek nad krávou a odvez ji na svou plochu. Nárazem ji soupeři vyklepneš. Sedlák píchá."}


static func pad(player: int) -> Vector2:
	return Vector2(-6.0 if player == 0 else 6.0, 0)


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_arena = Arena.rect(FIELD, true)
	_arena.bounce = 0.8
	for p in 2:
		_ships.append(_arena.add(pad(p), RADIUS))
	_herd = Herd.new(rng)
	_farmer = Farmer.new(rng)


## Joystick {x, y}, paprsek {beam = true, false}. Obojí platí i přes odpočet.
func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var beam: Variant = data.get("beam")
	if beam is bool:
		_held[player] = beam


func tick(delta: float) -> void:
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_advance()


func _advance() -> void:
	_rounds.tick(STEP)
	if not _rounds.playing():
		for s in _ships:
			s.vel = Vector2.ZERO
		return
	_fly()
	_herd.tick(STEP)
	_catch()
	for p in 2:
		_pull(p)
	for p in _farmer.tick(STEP, _low()):
		_stab(p)
	for p in 2:
		if not _cargo[p].is_empty() and _ships[p].pos.distance_to(pad(p)) < PAD:
			_rounds.add(p, 2 if _cargo[p].fat else 1)
			_cargo[p] = {}


func _beaming(player: int) -> bool:
	return _held[player] and _rounds.playing() and _stun[player] <= 0.0 and _cargo[player].is_empty()


# --- Let ---

func _fly() -> void:
	for p in 2:
		_stun[p] = maxf(0.0, _stun[p] - STEP)
		var power := PUSH * (1.0 + handicap[p])
		if _stun[p] > 0.0:
			power *= 0.25
		elif _beaming(p):
			power *= HOVER_PUSH
		elif not _cargo[p].is_empty():
			power *= LOADED_FAT if _cargo[p].fat else LOADED
		_ships[p].drag = HOVER_DRAG if _beaming(p) else DRAG
		_ships[p].push = _way[p] * power
	var before := [_ships[0].vel, _ships[1].vel]
	for hit: Dictionary in _arena.tick(STEP):
		if hit.b != null:
			_clash(before)
	for p in 2:
		_keep_away(p)


## Kdo do soupeře opravdu vrazil, tomu vyklepne náklad. Čelní srážka vyklepne oběma.
func _clash(before: Array) -> void:
	_bumps += 1
	var way := (_ships[1].pos - _ships[0].pos).normalized()
	for p in 2:
		var from: Vector2 = way if p == 1 else -way
		if before[1 - p].dot(from) >= RAM:
			_stun[p] = maxf(_stun[p], DAZE)
			_lose(p, from)


## Štít kolem cizí plochy loď vytlačí, vždycky zpátky do louky.
func _keep_away(player: int) -> void:
	var out := _ships[player].pos - pad(1 - player)
	if out.length() >= SHIELD:
		return
	var way := (out.normalized() + pad(player).normalized() * 1.3).normalized()
	_ships[player].pos += way * 7.0 * STEP
	_ships[player].vel -= way * minf(0.0, _ships[player].vel.dot(way))


func _lose(player: int, way: Vector2) -> void:
	_let_go(player)
	if _cargo[player].is_empty():
		return
	_herd.drop(_ships[player].pos + way * 0.5, _cargo[player].fat, FIELD)
	_cargo[player] = {}
	_lost[player] += 1


# --- Paprsek ---

func _let_go(player: int) -> void:
	if _herd.cows.has(_lifting[player]):
		_herd.cows[_lifting[player]].holder = -1
	_lifting[player] = -1
	_lift[player] = 0.0


## Volné krávy si rozeberou paprsky. Když by oba chytili tutéž, dostane ji bližší, jinak rozhodne los.
func _catch() -> void:
	var want: Array[int] = [-1, -1]
	for p in 2:
		if _lifting[p] >= 0 and (not _beaming(p) or _gap(p, _lifting[p]) > BEAM + 0.25):
			_let_go(p)
		if _lifting[p] < 0 and _beaming(p):
			want[p] = _under(p)
	if want[0] >= 0 and want[0] == want[1]:
		var gap := _gap(0, want[0]) - _gap(1, want[1])
		var first := rng.randi() % 2 if absf(gap) < 0.01 else int(gap > 0.0)
		want[1 - first] = -1
	for p in 2:
		if want[p] >= 0:
			_lifting[p] = want[p]
			_herd.cows[want[p]].holder = p


func _gap(player: int, cow: int) -> float:
	return _ships[player].pos.distance_to(_herd.cows[cow].pos)


func _under(player: int) -> int:
	var best := -1
	var least := BEAM
	for id: int in _herd.cows:
		var c: Dictionary = _herd.cows[id]
		if c.holder < 0 and c.down <= 0.0 and _gap(player, id) < least:
			least = _gap(player, id)
			best = id
	return best


func _pull(player: int) -> void:
	var id := _lifting[player]
	if id < 0:
		return
	var cow: Dictionary = _herd.cows[id]
	cow.pos = cow.pos.move_toward(_ships[player].pos, PULL * STEP)
	if _ships[player].vel.length() < STEADY:
		_lift[player] += STEP / (LIFT_FAT if cow.fat else LIFT)
	if _lift[player] >= 1.0:
		_cargo[player] = {fat = cow.fat}
		_loaded[player] += 1
		_let_go(player)
		_herd.cows.erase(id)


# --- Sedlák ---

## Nízko je loď s paprskem nebo s krávou.
func _low() -> Dictionary:
	var out := {}
	for p in 2:
		if _beaming(p) or not _cargo[p].is_empty():
			out[p] = _ships[p].pos
	return out


func _stab(player: int) -> void:
	var way := (_ships[player].pos - _farmer.pos).normalized()
	_stun[player] = STUN
	_stabbed[player] += 1
	_ships[player].vel += way * THROW
	_lose(player, way)


# --- Pohledy ---

func view_for(who: int) -> Dictionary:
	var v := _rounds.view().merged({lift = _lift.duplicate(), loaded = _loaded.duplicate(), lost = _lost.duplicate(),
			stabbed = _stabbed.duplicate(), cargo = _cargo.duplicate(true)})
	if who != PC:
		return v
	v.pos = _ships.map(_arena.shown)
	v.vel = _ships.map(func(s: Arena.Body) -> Vector2: return s.vel)
	v.beam = [_beaming(0), _beaming(1)]
	v.stun = _stun.map(func(s: float) -> bool: return s > 0.0)
	v.bumps = _bumps
	v.cows = {}
	for id: int in _herd.cows:
		var c: Dictionary = _herd.cows[id]
		v.cows[id] = {pos = c.pos, fat = c.fat, holder = c.holder, way = c.way, down = c.down > 0.0}
	v.farmer = {pos = _farmer.pos, facing = _farmer.facing, walking = _farmer.way != Vector2.ZERO,
			windup = _farmer.windup / Farmer.WINDUP, rest = _farmer.rest}
	return v


func result() -> Dictionary:
	return _rounds.result()
