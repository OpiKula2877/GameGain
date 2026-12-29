extends Minigame
## Kocour a myš v tmavém bytě. Dva poločasy po 25 s, po prvním se role prohodí. Vyhrává víc sýrů.
##
## Obrazovka PC je společná, proto na ní myš je jen tehdy, když ji kocour smí vidět: v kuželu jeho očí,
## těsně u něj nebo ve světle lampy. Úprk je slyšet a okusovaný sýr se hýbe. Kde je myš jinak, ví jen
## její telefon, ten dostává plánek bytu. Do pohledu PC ani kocoura se skrytá poloha nedostane vůbec.
##
## Vstup: {x, y} páka, {fire = true} úprk myši nebo skok kocoura.
## Pohled: Rounds.view(), mouse_player, eaten, caught, charge (tlačítko hráče, jen telefon).
## Telefon myši navíc map {me, facing, cat, cat_facing, cheeses, seen, down}.
## PC navíc cat {pos, facing, speed, pounce}, mouse {pos, facing, speed, run} nebo null, cheeses [{id, pos, bite}],
## eaten_at, caught_at a počítadla pounces, noises s noise_at.

const SECONDS := 25.0
const SHOW_SECONDS := 3.2

const CAT_RADIUS := 0.42
const CAT_SPEED := 3.4
const CAT_TURN := 8.0
const POUNCE_SPEED := 8.0
const POUNCE_SECONDS := 0.3
## Po dopadu se kocour chvíli sbírá.
const STUMBLE := 0.55
const CAT_REST := 1.9
const SIGHT := 4.2
const SIGHT_HALF_ANGLE := 0.56
## Takhle blízko kocour myš vycítí, i když kouká jinam.
const WHISKERS := 0.9

const MOUSE_RADIUS := 0.2
const MOUSE_SPEED := 3.5
const RUN_SPEED := 6.4
const RUN_SECONDS := 0.5
const MOUSE_REST := 2.0
const NOISE_GAP := 0.15

const CATCH := 0.62
const FINE := 2
const DOWN_SECONDS := 1.3
const SAFE_SECONDS := 1.4

const CHEESES := 4
const NIBBLE := 0.65
const NIBBLE_REACH := 0.45
## Pod touhle výchylkou se jen otáčí hlava.
const AIM_ZONE := 0.3

var _rounds := Rounds.new(0, 2, SECONDS, SHOW_SECONDS)
var _first := 0
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _cat := {pos = Vector2.ZERO, facing = Vector2.UP, speed = 0.0, dash = 0.0, rest = 0.0, stumble = 0.0}
var _mouse := {pos = Vector2.ZERO, facing = Vector2.RIGHT, speed = 0.0, dash = 0.0, rest = 0.0}
var _down := 0.0
var _safe := 0.0
var _seen := true
var _noise_in := 0.0
## Losuje se jednou, takže mají oba poločasy stejnou díru i pořadí sýrů.
var _hole := 0
var _spots: Array = []
var _next_spot := 0
var _cheeses: Array[Dictionary] = []
var _next_id := 0

var _pounces := 0
var _noises := 0
var _noise_at := Vector2.ZERO
var _eaten := 0
var _eaten_at := Vector2.ZERO
var _caught := 0
var _caught_at := Vector2.ZERO


func info() -> Dictionary:
	return {id = "kocour", title = "Kocour a myš", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Myš krade sýr a sebe vidí na telefonu. Kocour loví podle světla a hluku. Pak se role prohodí."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var last: Variant = memory.get("last_mouse")
	_first = 1 - int(last) if last is int and last in [0, 1] else rng.randi() % 2
	memory.last_mouse = _first
	_hole = rng.randi() % KocourFlat.HOLES.size()
	_spots = shuffled(KocourFlat.SPOTS, rng)
	_place()


func mouse_player() -> int:
	return _first if _rounds.index == 0 else 1 - _first


func _place() -> void:
	_cat.merge({pos = KocourFlat.CAT_START, facing = Vector2.UP, speed = 0.0, dash = 0.0, rest = 0.0, stumble = 0.0}, true)
	_crawl_out(_hole)
	_down = 0.0
	_seen = true
	_cheeses.clear()
	_next_spot = 0
	for i in CHEESES:
		_add_cheese(_mouse.pos)


func _crawl_out(hole: int) -> void:
	var at := KocourFlat.HOLES[hole]
	_mouse.merge({pos = at, facing = Vector2(-signf(at.x), 0), speed = 0.0, dash = 0.0, rest = 0.0}, true)
	_safe = SAFE_SECONDS


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var fire: Variant = data.get("fire")
	if not (fire is bool and fire) or not _rounds.playing():
		return
	if player != mouse_player():
		if _cat.rest <= 0.0:
			_cat.merge({dash = POUNCE_SECONDS, rest = CAT_REST}, true)
			_pounces += 1
	elif _mouse.rest <= 0.0 and _down <= 0.0:
		_mouse.merge({dash = RUN_SECONDS, rest = MOUSE_REST}, true)
		_noise_in = 0.0


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	if _rounds.tick(delta) == "kolo":
		_place()
	if not _rounds.playing():
		_cat.speed = 0.0
		_mouse.speed = 0.0
		return
	_move_cat(delta)
	if _down > 0.0:
		_down -= delta
		if _down <= 0.0:
			_respawn()
	else:
		_safe = maxf(0.0, _safe - delta)
		_move_mouse(delta)
		_nibble(delta)
	_tick_sight()
	if _down <= 0.0 and _safe <= 0.0 and _cat.pos.distance_to(_mouse.pos) < CATCH and not KocourFlat.covered(_mouse.pos) \
			and KocourFlat.sees(_cat.pos, _mouse.pos):
		_catch()


func _help(player: int) -> float:
	return 1.0 + handicap[player]


func _move_cat(delta: float) -> void:
	var p := 1 - mouse_player()
	_cat.rest = maxf(0.0, _cat.rest - delta * _help(p))
	_cat.stumble = maxf(0.0, _cat.stumble - delta)
	var speed := CAT_SPEED * _turn(_cat, _way[p], CAT_TURN, delta)
	if _cat.dash > 0.0:
		_cat.dash -= delta
		speed = POUNCE_SPEED
		if _cat.dash <= 0.0:
			_cat.stumble = STUMBLE
	elif _cat.stumble > 0.0:
		speed *= 0.2
	_walk(_cat, speed * _help(p), CAT_RADIUS, true, delta)


func _move_mouse(delta: float) -> void:
	var p := mouse_player()
	_mouse.rest = maxf(0.0, _mouse.rest - delta * _help(p))
	var speed := MOUSE_SPEED * _turn(_mouse, _way[p], 16.0, delta)
	if _mouse.dash > 0.0:
		_mouse.dash -= delta
		speed = RUN_SPEED
		_noise_in -= delta
		if _noise_in <= 0.0:
			_noise_in = NOISE_GAP
			_noises += 1
			_noise_at = _mouse.pos
	_walk(_mouse, speed * _help(p), MOUSE_RADIUS, false, delta)


## Natočí tělo podle páky a vrátí, jak velkou část rychlosti dostane. Při skoku se skoro nezatáčí.
static func _turn(body: Dictionary, way: Vector2, speed: float, delta: float) -> float:
	var tilt := way.length()
	if tilt < 0.08:
		return 0.0
	var turn: float = body.facing.angle_to(way)
	var most := speed * delta * (0.15 if body.dash > 0.0 else 1.0)
	body.facing = body.facing.rotated(clampf(turn, -most, most)).normalized()
	return clampf((tilt - AIM_ZONE) / (0.85 - AIM_ZONE), 0.0, 1.0) * maxf(0.25, cos(turn))


static func _walk(body: Dictionary, speed: float, radius: float, cat: bool, delta: float) -> void:
	var from: Vector2 = body.pos
	# Po kouscích kratších než tloušťka zdi, aby ji skok nepřeskočil.
	var steps := maxi(1, ceili(speed * delta / 0.12))
	for i in steps:
		body.pos = KocourFlat.push_out(body.pos + body.facing * speed * delta / steps, radius, cat)
	body.speed = body.pos.distance_to(from) / delta


func _tick_sight() -> void:
	_seen = _down <= 0.0 and _is_visible(_mouse.pos)


func _is_visible(at: Vector2) -> bool:
	if KocourFlat.covered(at):
		return false
	var gap: Vector2 = at - _cat.pos
	var in_cone := gap.length() < SIGHT and absf(_cat.facing.angle_to(gap)) < SIGHT_HALF_ANGLE
	if (in_cone or gap.length() < WHISKERS) and KocourFlat.sees(_cat.pos, at):
		return true
	return KocourFlat.LAMPS.any(func(l: Vector3) -> bool: return at.distance_to(Vector2(l.x, l.y)) < l.z)


# --- Sýr ---

## Další místo v pořadí, kde ještě sýr neleží a není hned u from.
func _add_cheese(from: Vector2) -> void:
	for i in _spots.size() * 2:
		var at: Vector2 = _spots[_next_spot % _spots.size()]
		_next_spot += 1
		if at.distance_to(from) > 3.0 and not _cheeses.any(func(c: Dictionary) -> bool: return c.pos.distance_to(at) < 1.5):
			_cheeses.append({id = _next_id, pos = at, bite = 0.0})
			_next_id += 1
			return


func _nibble(delta: float) -> void:
	for c in _cheeses:
		if c.pos.distance_to(_mouse.pos) < NIBBLE_REACH:
			c.bite += delta / NIBBLE * _help(mouse_player())
			if c.bite >= 1.0:
				_eat(c)
			return


func _eat(cheese: Dictionary) -> void:
	_cheeses.erase(cheese)
	_eaten += 1
	_eaten_at = cheese.pos
	_rounds.add(mouse_player())
	_add_cheese(cheese.pos)


# --- Chycení ---

func _catch() -> void:
	_caught += 1
	_caught_at = _mouse.pos
	_down = DOWN_SECONDS
	_seen = false
	_rounds.add(mouse_player(), -FINE)


## Leze z jedné ze dvou děr, které má kocour nejdál.
func _respawn() -> void:
	_down = 0.0
	var order := range(KocourFlat.HOLES.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return KocourFlat.HOLES[a].distance_to(_cat.pos) > KocourFlat.HOLES[b].distance_to(_cat.pos))
	var far: Array = order.slice(0, 2).filter(func(i: int) -> bool: return KocourFlat.HOLES[i].distance_to(_cat.pos) > 5.0)
	_crawl_out(far[rng.randi() % far.size()] if not far.is_empty() else order[0])


# --- Pohledy ---

func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.mouse_player = mouse_player()
	v.eaten = _eaten
	v.caught = _caught
	if who == PC:
		return v.merged(_pc_view())
	var body := _mouse if who == v.mouse_player else _cat
	v.charge = 1.0 - body.rest / (MOUSE_REST if who == v.mouse_player else CAT_REST)
	if who == v.mouse_player:
		v.map = {me = _mouse.pos, facing = _mouse.facing, cat = _cat.pos, cat_facing = _cat.facing,
				cheeses = _cheeses.map(func(c: Dictionary) -> Vector2: return c.pos), seen = _seen and _rounds.playing(), down = _down > 0.0}
	return v


func _pc_view() -> Dictionary:
	# Mimo hru se svítí a myš je vidět.
	var shown := _down <= 0.0 and (_seen or not _rounds.playing())
	return {cat = {pos = _cat.pos, facing = _cat.facing, speed = _cat.speed, pounce = _cat.dash > 0.0},
			mouse = {pos = _mouse.pos, facing = _mouse.facing, speed = _mouse.speed, run = _mouse.dash > 0.0} if shown else null,
			cheeses = _cheeses.map(func(c: Dictionary) -> Dictionary: return {id = c.id, pos = c.pos, bite = c.bite}),
			eaten_at = _eaten_at, caught_at = _caught_at, pounces = _pounces, noises = _noises, noise_at = _noise_at}


func result() -> Dictionary:
	return _rounds.result()
