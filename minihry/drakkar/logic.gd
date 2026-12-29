extends Minigame
## Drakkar: každý má vesla na jednom boku. Jen levý zatáčí doprava, jen pravý doleva, spolu rovně.
## Proplout mezi krami a pod oblouky mořského hada k molu, do minuty a s nejvýš čtyřmi ranami.
##
## Vstup: {row = true} jeden záběr.
## Pohled: phase, ready_in, left, total, along (kus cesty 0 až 1), strokes, holes, spare (kolik ran
## ještě vydrží), why. PC navíc x, heading, speed, s, floes, snakes, bump_at, together.

const SECONDS := 60.0
const READY := 3.0
const SHOW_SECONDS := 3.6
const STEP := 1.0 / 60.0
const LENGTH := 95.0
const HALF := 5.5
const HOLES := 4
const REST := 0.42
const STROKE := 0.52
const DRAG := 0.55
const TURN := 0.34
const TURN_DRAG := 1.9
const MOST_TURN := 0.9
## Loď sama trochu srovnává příď po proudu.
const KEEL := 0.35
## Záběry do téhle doby od sebe platí za společné a loď po nich poskočí.
const SYNC := 0.16
const MERCY := 1.5
## Loď pro nárazy: tři kruhy za sebou.
const HULL := [-1.35, 0.0, 1.35]
const HULL_RADIUS := 0.5
const ARCH := 4.56
const LEG := 0.42

## "pripravit", "plavba", "konec"
var phase := "pripravit"
var x := 0.0
var s := 0.0
var heading := 0.0
var speed := 0.0
## {x, s, r, hit}
var floes: Array[Dictionary] = []
## {s, wide, pace, shift}
var snakes: Array[Dictionary] = []

var _spin := 0.0
var _wait := READY
var _left := SECONDS
var _rest_time := 0.0
var _clock := 0.0
var _pause: Array[float] = [0.0, 0.0]
var _last: Array[float] = [-9.0, -9.0]
var _strokes: Array[int] = [0, 0]
var _together := 0
var _holes := 0
var _mercy := 0.0
var _bump_at := Vector2.ZERO
## "molo", "potopa" nebo "pozde".
var _why := ""


func info() -> Dictionary:
	return {id = "drakkar", title = "Drakkar", kind = "coop", maps = ["valhala"], controls = ["tah"],
			rules = "Každý vesluje na jednom boku, tahem dolů. Spolu jedete rovně, sám otáčíš loď. Do minuty k molu."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_lay_course()


## Kry po řadách, mezi nimi se klikatí volná cesta. Dvakrát ji kříží had.
func _lay_course() -> void:
	for at in [36.0, 71.0]:
		snakes.append({s = at, wide = rng.randf_range(0.7, 1.2), pace = rng.randf_range(0.5, 0.75), shift = rng.randf() * TAU})
	var free := 0.0
	var at := 11.0
	while at < LENGTH - 7.0:
		free = clampf(free + rng.randf_range(-2.4, 2.4), -3.4, 3.4)
		if snakes.all(func(k: Dictionary) -> bool: return absf(k.s - at) > 6.0):
			for side in [-1.0, 1.0]:
				_lay_floe(free, side, at)
		at += lerpf(6.6, 5.2, at / LENGTH)


func _lay_floe(free: float, side: float, at: float) -> void:
	var r := rng.randf_range(0.65, 1.15)
	var near := free + side * (r + 1.35)
	var far := side * (HALF - r * 0.5)
	if (far - near) * side < 0.0 or rng.randf() < 0.12:
		return
	floes.append({x = lerpf(near, far, rng.randf() * 0.8), s = at + rng.randf_range(-1.0, 1.0), r = r, hit = false})


## Posun hada do strany v daném okamžiku.
static func slither(snake: Dictionary, clock: float) -> float:
	return snake.wide * sin(clock * snake.pace + snake.shift)


## Kde mají oblouky hada nohy. Mezi nimi se dá proplout.
static func legs(shift: float) -> Array[float]:
	var out: Array[float] = []
	for k in range(-2, 2):
		out.append((k + 0.5) * ARCH + shift)
	return out


func handle_input(player: int, data: Dictionary) -> void:
	var row: Variant = data.get("row")
	if not (row is bool and row) or phase != "plavba" or _pause[player] > 0.0:
		return
	_pause[player] = REST
	_strokes[player] += 1
	speed += STROKE * (1.0 + handicap[player])
	_spin += TURN if player == 0 else -TURN
	_last[player] = _clock
	if _clock - _last[1 - player] < SYNC:
		_together += 1
		speed += 0.2


func tick(delta: float) -> void:
	match phase:
		"pripravit":
			_wait -= delta
			if _wait <= 0.0:
				phase = "plavba"
		"plavba":
			_rest_time += delta
			while _rest_time >= STEP and phase == "plavba":
				_rest_time -= STEP
				_sail(STEP)
		"konec":
			_wait -= delta


func _sail(dt: float) -> void:
	_clock += dt
	_left -= dt
	_mercy = maxf(0.0, _mercy - dt)
	for p in 2:
		_pause[p] = maxf(0.0, _pause[p] - dt)
	speed *= exp(-DRAG * dt)
	_spin = (_spin - heading * KEEL * dt) * exp(-TURN_DRAG * dt)
	heading = clampf(heading + _spin * dt, -MOST_TURN, MOST_TURN)
	x += sin(heading) * speed * dt
	s = maxf(0.0, s + cos(heading) * speed * dt)
	if absf(x) > HALF - HULL_RADIUS:
		# Břeh loď jen odrazí zpátky do proudu.
		x = signf(x) * (HALF - HULL_RADIUS)
		_spin -= signf(x) * 1.5 * dt
		speed *= exp(-0.8 * dt)
	if _mercy <= 0.0:
		_check_hits()
	if phase == "plavba" and s >= LENGTH:
		_end("molo")
	elif phase == "plavba" and _left <= 0.0:
		_end("pozde")


func _check_hits() -> void:
	for along: float in HULL:
		var at := Vector2(x + sin(heading) * along, s + cos(heading) * along)
		for floe in floes:
			if not floe.hit and at.distance_to(Vector2(floe.x, floe.s)) < HULL_RADIUS + floe.r * 0.85:
				floe.hit = true
				_crash(Vector2(floe.x, floe.s))
				return
		for snake in snakes:
			if absf(snake.s - at.y) > 1.0:
				continue
			for leg in legs(slither(snake, _clock)):
				if at.distance_to(Vector2(leg, snake.s)) < HULL_RADIUS + LEG:
					_crash(Vector2(leg, snake.s))
					return


func _crash(at: Vector2) -> void:
	_holes += 1
	_mercy = MERCY
	_bump_at = at
	speed *= 0.45
	_spin += 0.35 if x > at.x else -0.35
	if _holes > HOLES:
		_end("potopa")


func _end(why: String) -> void:
	_why = why
	phase = "konec"
	_wait = SHOW_SECONDS


func view_for(who: int) -> Dictionary:
	var v := {phase = phase, ready_in = maxf(0.0, _wait) if phase == "pripravit" else 0.0, left = maxf(0.0, _left), total = SECONDS,
			along = clampf(s / LENGTH, 0.0, 1.0), strokes = _strokes.duplicate(), holes = _holes, spare = maxi(0, HOLES - _holes), why = _why}
	if who != PC:
		return v
	v.x = x
	v.s = s
	v.heading = heading
	v.speed = speed
	v.floes = floes.duplicate(true)
	v.snakes = snakes.map(func(k: Dictionary) -> Dictionary: return {s = k.s, shift = slither(k, _clock)})
	v.bump_at = _bump_at
	v.together = _together
	return v


func result() -> Dictionary:
	return {success = _why == "molo"} if phase == "konec" and _wait <= 0.0 else {}
