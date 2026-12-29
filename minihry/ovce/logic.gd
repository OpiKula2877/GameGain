extends Minigame
## Ovce: společné nahánění stáda do ohrady. Ovce utíkají od figurek a černá si dělá, co chce.
##
## Vstup: {x, y} joystick.
## Pohled: ready_in, left, total, home (kolik je v ohradě), need, all, over, success.
## PC navíc pos, facing, speed a sheep [{pos, facing, speed, home, black, scared}].

const READY := 3.0
const SECONDS := 50.0
const SHOW_SECONDS := 3.4
const FLOCK := 10
const NEED := 8
## Pastvina a za jejím zadním plotem ohrada, vchod je v plotě uprostřed.
const FIELD := Rect2(-6.5, -2.0, 13.0, 6.3)
const PEN := Rect2(-1.9, -4.7, 3.8, 2.7)
const GATE := Vector2(0, -2.0)
const GATE_HALF := 1.5
const SHEPHERD_SPEED := 3.7
const SHEEP_SPEED := 2.9
const FEAR := 2.2
## Ovce drží od plotu odstup, aby se za ně dalo vejít.
const MARGIN := 0.8

var _time := -READY
var _over := -1.0
var _pos: Array[Vector2] = [Vector2(-2.2, 3.4), Vector2(2.2, 3.4)]
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[Vector2] = [Vector2.UP, Vector2.UP]
## {pos, vel, facing, home, black, scared, drift, whim}
var _sheep: Array[Dictionary] = []


func info() -> Dictionary:
	return {id = "ovce", title = "Ovce", kind = "coop", controls = ["joystick"], landscape = true, maps = ["kopec"],
			rules = "Nažeňte 8 ovcí z 10 do ohrady. Utíkají od vás. Černá má vlastní názor."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for i in FLOCK:
		var at := Vector2(-4.4 + 2.2 * (i % 5), 0.2 + 1.5 * (i / 5)) + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.4, 0.4))
		_sheep.append({pos = at, vel = Vector2.ZERO, facing = Vector2.from_angle(rng.randf() * TAU), home = false, black = false,
				scared = false, drift = Vector2.ZERO, whim = rng.randf_range(0.5, 2.5)})
	_sheep[rng.randi() % FLOCK].black = true


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.04))
		delta -= 0.04


func _advance(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		_graze(delta)
		return
	_time += delta
	if _time < 0.0:
		return
	var room := FIELD.grow(-0.25)
	for p in 2:
		_pos[p] = (_pos[p] + _way[p] * SHEPHERD_SPEED * delta).clamp(room.position, room.end)
		if _way[p].length() > 0.1:
			_facing[p] = _way[p].normalized()
	_graze(delta)
	if _home() >= NEED or _time >= SECONDS:
		_over = 0.0


func _home() -> int:
	return _sheep.filter(func(s: Dictionary) -> bool: return s.home).size()


func _graze(delta: float) -> void:
	for s in _sheep:
		var push := _wander(s, delta) + _apart(s)
		s.scared = false
		if s.home:
			s.vel += (push + (PEN.get_center() - s.pos) * 0.5) * delta
			s.vel *= exp(-3.0 * delta)
			_step(s, PEN.grow(-0.45), delta)
			continue
		push += _flee(s)
		if s.scared:
			push += _together(s) + _homing(s)
		push += _off_the_fence(s)
		s.vel += push * delta
		s.vel = (s.vel * exp(-3.2 * delta)).limit_length(SHEEP_SPEED)
		_step(s, FIELD.grow(-0.4), delta)


## Černá ovce se občas rozběhne, kam se jí zrovna chce.
func _wander(s: Dictionary, delta: float) -> Vector2:
	s.whim -= delta
	if s.whim <= 0.0:
		s.whim = rng.randf_range(0.8, 1.6) if s.black else rng.randf_range(1.5, 3.5)
		var power := 1.2
		if s.black and not s.home and rng.randf() < 0.45:
			power = 7.5
		s.drift = Vector2.from_angle(rng.randf() * TAU) * power * (0.0 if rng.randf() < 0.35 else 1.0)
	return s.drift


func _flee(s: Dictionary) -> Vector2:
	var out := Vector2.ZERO
	for p in _pos:
		var gap: Vector2 = s.pos - p
		var far := gap.length()
		if far < FEAR:
			s.scared = true
			out += (gap / far if far > 0.01 else Vector2.UP) * (1.0 - far / FEAR) * 19.0
	return out


func _apart(s: Dictionary) -> Vector2:
	var out := Vector2.ZERO
	for o in _sheep:
		var gap: Vector2 = s.pos - o.pos
		var far := gap.length()
		if far > 0.001 and far < 0.85:
			out += gap / far * (0.85 - far) * 16.0
	return out


## Vyplašené ovce se drží u sebe, černá ne.
func _together(s: Dictionary) -> Vector2:
	if s.black:
		return Vector2.ZERO
	var middle := Vector2.ZERO
	var count := 0
	for o in _sheep:
		if not o.home and o.pos.distance_to(s.pos) < 2.6:
			middle += o.pos
			count += 1
	return (middle / count - s.pos) * 1.2


## Kousek před bránou už vyplašená ovce pozná, kudy ven z maléru.
func _homing(s: Dictionary) -> Vector2:
	var gap: Vector2 = GATE + Vector2(0, -0.8) - s.pos
	return gap.normalized() * 5.0 if gap.length() < 2.4 else Vector2.ZERO


func _off_the_fence(s: Dictionary) -> Vector2:
	var out := Vector2.ZERO
	var room := FIELD.grow(-MARGIN)
	out.x = maxf(0.0, room.position.x - s.pos.x) - maxf(0.0, s.pos.x - room.end.x)
	out.y = -maxf(0.0, s.pos.y - room.end.y)
	if absf(s.pos.x) > GATE_HALF:
		out.y += maxf(0.0, room.position.y - s.pos.y)
	return out * 22.0


func _step(s: Dictionary, room: Rect2, delta: float) -> void:
	var next: Vector2 = s.pos + s.vel * delta
	if s.vel.length() > 0.25:
		s.facing = s.vel.normalized()
	if not s.home and absf(next.x) < GATE_HALF - 0.25 and next.y < room.position.y:
		if next.y < GATE.y - 0.35:
			s.home = true
		s.pos = next
		return
	if s.home:
		# Dovnitř dojde sama, i když ještě stojí ve vratech.
		s.pos = Vector2(clampf(next.x, room.position.x, room.end.x), clampf(next.y, room.position.y, maxf(room.end.y, s.pos.y - 1.2 * delta)))
		return
	s.pos = next.clamp(room.position, room.end)


func view_for(who: int) -> Dictionary:
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS), total = SECONDS,
			home = _home(), need = NEED, all = FLOCK, over = _over >= 0.0, success = _home() >= NEED}
	if who != PC:
		return v
	v.pos = _pos.duplicate()
	v.facing = _facing.duplicate()
	v.speed = [0.0, 0.0] if _over >= 0.0 or _time < 0.0 else _way.map(func(w: Vector2) -> float: return w.length() * SHEPHERD_SPEED)
	v.sheep = _sheep.map(func(s: Dictionary) -> Dictionary:
		return {pos = s.pos, facing = s.facing, speed = s.vel.length(), home = s.home, black = s.black, scared = s.scared})
	return v


func result() -> Dictionary:
	return {success = _home() >= NEED} if _over >= SHOW_SECONDS else {}
