extends Minigame
## Stěhování gauče: každý drží jeden konec a řídí ho pákou. Gauč je tuhý, schodiště úzké a sousedé všude.
##
## Vstup: {x, y} páka, směry podle obrazovky PC. Schodiště se náhodně zrcadlí, uvnitř se počítá vždycky
## stejně a převádí se jen vstup a pohled.
## Telefon dostane fázi, čas, nárazy a kus cesty. PC navíc gauč, lidi, dveře a věci na chodbě.

const SECONDS := 60.0
const READY := 3.0
const SHOW_SECONDS := 4.0
const STEP := 1.0 / 60.0
const MOST := 5
## Po nárazu se chvíli další nepočítá, ať jeden roh nestojí tři.
const MERCY := 0.9

## "pripravit", "nesou", "konec"
var phase := "pripravit"
var stairs: StehovaniStairs
var couch := StehovaniCouch.new()
var people: StehovaniPeople
var mirror := 1.0
var hits := 0

var _left := SECONDS
var _wait := READY
var _rest := 0.0
var _mercy := 0.0
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## Jak to dopadlo: "doma", "pozde" nebo "rozbity".
var _why := ""
var _last_hit := {}


func info() -> Dictionary:
	return {id = "stehovani", title = "Stěhování gauče", kind = "coop", controls = ["joystick"], landscape = true,
			rules = "Každý nese jeden konec gauče. Doneste ho do minuty nahoru. Pátý náraz ještě snese, šestý ne."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	mirror = 1.0 if rng.randf() < 0.5 else -1.0
	var last: Variant = memory.get("last_front")
	var front: int = 1 - last if last is int and last in [0, 1] else rng.randi() % 2
	memory.last_front = front
	couch.angle = 0.0 if front == 1 else PI
	stairs = StehovaniStairs.make(rng)
	people = StehovaniPeople.new(rng)


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data) * Vector2(mirror, 1.0)


func obstacles() -> Dictionary:
	var circles: Array[Dictionary] = stairs.clutter.duplicate()
	circles.append_array(people.circles())
	return {walls = StehovaniStairs.walls, circles = circles}


func tick(delta: float) -> void:
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_advance()


func _advance() -> void:
	if phase != "nesou":
		_wait -= STEP
		if phase == "pripravit" and _wait <= 0.0:
			phase = "nesou"
		return
	_left = maxf(0.0, _left - STEP)
	_mercy -= STEP
	people.tick(STEP, couch)
	var hit := couch.step(STEP, _way, obstacles())
	if not hit.is_empty() and _mercy <= 0.0:
		_crash(hit)
	if hits > MOST:
		_finish("rozbity")
	elif StehovaniStairs.row_of(couch.pos) == 2 and minf(couch.end(0).x, couch.end(1).x) > StehovaniStairs.HOME:
		_finish("doma")
	elif _left <= 0.0:
		_finish("pozde")


func _crash(hit: Dictionary) -> void:
	hits += 1
	_mercy = MERCY
	var what: Variant = hit.what
	var kind := "zed"
	if what is Dictionary:
		kind = "soused%d" % what.who if what.has("who") else what.kind
	_last_hit = {at = _shown(hit.at), kind = kind}


func _finish(why: String) -> void:
	_why = why
	phase = "konec"
	_wait = SHOW_SECONDS
	couch.stop()


func _shown(at: Vector2) -> Vector2:
	return at * Vector2(mirror, 1.0)


func view_for(who: int) -> Dictionary:
	var v := {phase = phase, ready_in = maxf(0.0, _wait) if phase == "pripravit" else 0.0, left = _left, total = SECONDS,
			mirror = mirror, hits = hits, most = MOST, progress = StehovaniStairs.progress(couch.pos), why = _why}
	if who != PC:
		return v
	v.merge({pos = _shown(couch.pos), angle = couch.angle if mirror > 0.0 else PI - couch.angle, crash = _last_hit,
			ways = [_shown(_way[0]), _shown(_way[1])], clutter = _clutter(), doors = _doors(),
			walker = {at = _shown(people.walker.at), way = people.walker.way * mirror, stuck = people.walker.stuck > 0.0}})
	return v


func _clutter() -> Array:
	return stairs.clutter.map(func(c: Dictionary) -> Dictionary: return {kind = c.kind, at = _shown(c.at)})


func _doors() -> Array:
	var out := []
	for i in people.doors.size():
		var d: Dictionary = people.doors[i]
		out.append({state = d.state, out = d.out, at = _shown(StehovaniPeople.spot(i, d.out))})
	return out


func result() -> Dictionary:
	return {success = _why == "doma"} if phase == "konec" and _wait <= 0.0 else {}
