extends Minigame
## Hokejbal mezi garážemi. S míčkem tlačítko napřahuje a puštění střílí, bez míčku je to ráz tělem.
##
## Vstup: {x, y} páka, {hold = true | false} stisk a puštění, {calm = true} nová obrazovka telefonu.
## Pohled má základ z HokejbalMatch. Telefon navíc has_ball, charge a hits. PC navíc pos, vel, facing,
## ball, ball_vel, owner, charge, ramming, dazed a počítadla shots, rams, hits, bounces, saves, pops.

const NEED := 3
const SECONDS := 60.0
const START := 3.2

const RUN := 5.7
const CARRY := 0.9
const AIM := 0.5
## Střela: ťuknutí, plný nápřah a jak dlouho trvá.
const SHOT := 8.5
const SHOT_MORE := 12.5
const CHARGE_SECONDS := 0.8

const RAM_SPEED := 6.5
const RAM_SECONDS := 0.3
const RAM_REST := 1.5
const RAM_BLOW := 6.0
const DAZE := 0.55
## Když se míček tak dlouho nehne z místa, vyletí do středu.
const STALL := 5.0
const STALL_AREA := 1.2

var _match := HokejbalMatch.new(NEED, SECONDS)
var _rink: HokejbalRink
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _held: Array[bool] = [false, false]
var _charge: Array[float] = [0.0, 0.0]
var _ramming: Array[float] = [0.0, 0.0]
var _rest: Array[float] = [0.0, 0.0]
var _daze: Array[float] = [0.0, 0.0]
var _shots: Array[int] = [0, 0]
var _rams: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _pops := 0
var _anchor := Vector2.ZERO
var _still := 0.0


func info() -> Dictionary:
	return {id = "hokejbal", title = "Hokejbal", kind = "duel", controls = ["joystick", "podrzeni"], landscape = true,
			rules = "Podrž a pusť, to je střela. Bez míčku je tlačítko ráz. Hraje se na tři góly."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_rink = HokejbalRink.new(rng)
	_kick_off(-1)


func _kick_off(to_player: int) -> void:
	_rink.kick_off(START, to_player)
	for p in 2:
		_charge[p] = 0.0
		_ramming[p] = 0.0
		_rest[p] = 0.0
		_daze[p] = 0.0
	_anchor = _rink.ball
	_still = 0.0


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	if data.get("calm") is bool and data.calm:
		_held[player] = false
		_charge[player] = 0.0
	var hold: Variant = data.get("hold")
	if hold is bool:
		if hold and not _held[player]:
			_press(player)
		elif not hold and _held[player]:
			_release(player)
		_held[player] = hold


func _press(p: int) -> void:
	if not _match.playing() or _rink.owner == p or _rest[p] > 0.0 or _daze[p] > 0.0:
		return
	_rest[p] = RAM_REST
	_ramming[p] = RAM_SECONDS
	_rams[p] += 1
	_rink.runners[p].vel += _rink.facing[p] * RAM_SPEED


func _release(p: int) -> void:
	if _match.playing() and _rink.owner == p:
		_shots[p] += 1
		_rink.shoot(p, SHOT + SHOT_MORE * _charge[p])
	_charge[p] = 0.0


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	if _match.tick(delta) == "vhazovani":
		_kick_off(_rink.goal)
	if _match.phase == "pripravit" or _match.phase == "konec":
		return
	for p in 2:
		_steer(p, delta)
	for hit: Dictionary in _rink.tick(delta):
		if hit.b != null and not hit.a.fixed and not hit.b.fixed:
			_clash()
	if not _match.playing():
		return
	if _rink.goal >= 0:
		_match.goal(1 - _rink.goal)
		return
	_watch_stalling(delta)


func _steer(p: int, delta: float) -> void:
	_rest[p] = maxf(0.0, _rest[p] - delta)
	_ramming[p] = maxf(0.0, _ramming[p] - delta)
	_daze[p] = maxf(0.0, _daze[p] - delta)
	var mine := _rink.owner == p
	var aiming := mine and _held[p]
	_charge[p] = minf(1.0, _charge[p] + delta / CHARGE_SECONDS) if aiming else 0.0
	var way := _way[p] if _match.playing() else Vector2.ZERO
	var speed := RUN * (1.0 + handicap[p])
	if _daze[p] > 0.0:
		speed *= 0.25
	elif aiming:
		speed *= AIM
	elif mine:
		speed *= CARRY
	_rink.way[p] = way
	_rink.aiming[p] = aiming
	_rink.runners[p].push = way * speed * HokejbalRink.DRAG


func _clash() -> void:
	var between := (_rink.runners[1].pos - _rink.runners[0].pos).normalized()
	for p in 2:
		if _ramming[p] <= 0.0:
			continue
		var other := 1 - p
		var way := between * (1.0 if p == 0 else -1.0)
		_ramming[p] = 0.0
		_hits[other] += 1
		_daze[other] = DAZE
		_rink.runners[other].vel += way * RAM_BLOW * (1.0 + handicap[p]) / (1.0 + handicap[other])
		_rink.knock(other, way * 6.5)


func _watch_stalling(delta: float) -> void:
	if _rink.ball.distance_to(_anchor) > STALL_AREA:
		_anchor = _rink.ball
		_still = 0.0
		return
	_still += delta
	if _still < STALL:
		return
	_still = 0.0
	_pops += 1
	_rink.owner = -1
	_rink.miss = [0.5, 0.5] as Array[float]
	_rink.ball_vel = (-_rink.ball).normalized().rotated(rng.randf_range(-0.7, 0.7)) * 9.0 \
			if _rink.ball.length() > 0.5 else Vector2.from_angle(rng.randf() * TAU) * 9.0


func view_for(who: int) -> Dictionary:
	var v := _match.view()
	v.hits = _hits.duplicate()
	if who != PC:
		v.has_ball = _rink.owner == who
		# S míčkem kruh ukazuje nápřah, bez něj odpočinek po rázu. Záporný se nekreslí.
		v.charge = 1.0 - _rest[who] / RAM_REST
		if v.has_ball:
			v.charge = _charge[who] if _held[who] else -1.0
		return v
	v.merge({pos = _rink.runners.map(_rink.shown), vel = _rink.runners.map(func(b: Arena.Body) -> Vector2: return b.vel),
			facing = _rink.facing.duplicate(), ball = _rink.shown_ball(), ball_vel = _rink.ball_vel, owner = _rink.owner,
			charge = _charge.duplicate(), ramming = _ramming.map(func(r: float) -> bool: return r > 0.0),
			dazed = _daze.map(func(d: float) -> bool: return d > 0.0), shots = _shots.duplicate(), rams = _rams.duplicate(),
			bounces = _rink.bounces, saves = _rink.saves, pops = _pops})
	return v


func result() -> Dictionary:
	return _match.result()
