extends Minigame
## Tanky v bludišti. První na pět zásahů, nebo kdo jich má po čase víc. Střely se zpočátku
## neodrážejí, později čím dál víckrát. Vlastní střela neublíží.
##
## Vstup: {x, y} joystick (mírné vychýlení jen otáčí), {fire = true}.
## Pohled: Rounds.view(), charge (nabití 0 až 1), bounce (kolik odrazů dostane nová střela), hits, down,
## safe. PC navíc walls, pos, facing, speed, fired, sparks, spark_at, hit_at
## a shots [{id, owner, pos, vel, left}].

const NEED := 5
const SECONDS := 75.0
const SHOW_SECONDS := 3.0

const RADIUS := 0.32
const SPEED := 2.5
const TURN := 9.0
## Pod touhle výchylkou se tank jen otáčí, aby šlo přesně mířit.
const AIM_ZONE := 0.45

const RELOAD := 3.2
const SHOT_SPEED := 5.4
const SHOT_RADIUS := 0.09
const SHOT_LIFE := 7.0
const SHOT_STEP := 0.05
## Od které sekundy kolik odrazů.
const BOUNCES := {0.0: 0, 25.0: 2, 40.0: 3, 52.0: 5, 63.0: 8}

const DOWN_SECONDS := 1.3
const SAFE_SECONDS := 1.8

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _maze: TankMaze
var _pos: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _speed: Array[float] = [0.0, 0.0]
var _reload: Array[float] = [0.0, 0.0]
var _down: Array[float] = [0.0, 0.0]
var _safe: Array[float] = [0.0, 0.0]
var _shots: Array[Dictionary] = []
var _next_id := 0
## Počítadla pro scénu a telefon.
var _fired: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _hit_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _sparks := 0
var _spark_at := Vector2.ZERO


func info() -> Dictionary:
	return {id = "tanky", title = "Tanky", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Pět zásahů vyhrává. Střely se časem začnou odrážet, vlastní ti neublíží. Mírně nakloněný joystick jen míří."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_maze = TankMaze.new(rng)
	_pos = [Vector2(0.5, TankMaze.SIZE.y * 0.5), Vector2(TankMaze.SIZE.x - 0.5, TankMaze.SIZE.y * 0.5)]


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var fire: Variant = data.get("fire")
	if fire is bool and fire and _rounds.playing() and _reload[player] <= 0.0 and _down[player] <= 0.0:
		_shoot(player)


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	_rounds.tick(delta)
	if not _rounds.playing():
		_speed = [0.0, 0.0]
		return
	for p in 2:
		_reload[p] = maxf(0.0, _reload[p] - delta * (1.0 + handicap[p]))
		_safe[p] = maxf(0.0, _safe[p] - delta)
		if _down[p] > 0.0:
			_down[p] -= delta
			if _down[p] <= 0.0:
				_respawn(p)
		else:
			_drive(p, delta)
	_part()
	_fly(delta)


func _drive(p: int, delta: float) -> void:
	var tilt := _way[p].length()
	if tilt < 0.08:
		_speed[p] = 0.0
		return
	var turn := _facing[p].angle_to(_way[p])
	_facing[p] = _facing[p].rotated(clampf(turn, -TURN * delta, TURN * delta)).normalized()
	# Dokud míří jinam, jede pomaleji, aby nevyjížděl ze zatáček širokým obloukem.
	var power := clampf((tilt - AIM_ZONE) / (0.85 - AIM_ZONE), 0.0, 1.0) * maxf(0.0, cos(turn))
	_speed[p] = SPEED * power * (1.0 + handicap[p])
	_pos[p] = _maze.push_out(_pos[p] + _facing[p] * _speed[p] * delta, RADIUS)


## Tanky sebou neprojedou.
func _part() -> void:
	var gap := _pos[1] - _pos[0]
	if _down[0] > 0.0 or _down[1] > 0.0 or gap.length() >= RADIUS * 2.0:
		return
	var way := gap.normalized() if gap.length() > 0.001 else Vector2.RIGHT
	var push := way * (RADIUS * 2.0 - gap.length()) * 0.5
	_pos[0] = _maze.push_out(_pos[0] - push, RADIUS)
	_pos[1] = _maze.push_out(_pos[1] + push, RADIUS)


func _bounce() -> int:
	var out := 0
	for from: float in BOUNCES:
		if _rounds.played() >= from:
			out = BOUNCES[from]
	return out


func _shoot(p: int) -> void:
	_reload[p] = RELOAD
	_fired[p] += 1
	_safe[p] = 0.0
	_shots.append({id = _next_id, owner = p, pos = _pos[p], vel = _facing[p] * SHOT_SPEED, left = _bounce(), life = SHOT_LIFE})
	_next_id += 1


func _fly(delta: float) -> void:
	var steps := ceili(SHOT_SPEED * delta / SHOT_STEP)
	for i in steps:
		for s in _shots:
			_move(s, delta / steps)
		_clash()
		_shots = _shots.filter(func(s: Dictionary) -> bool: return s.life > 0.0)


## Každá osa zvlášť, takže se střela od zdi odrazí jako kulečníková koule.
func _move(s: Dictionary, delta: float) -> void:
	s.life -= delta
	for axis in 2:
		var next: Vector2 = s.pos
		next[axis] += s.vel[axis] * delta
		if not _maze.touches(next, SHOT_RADIUS):
			s.pos = next
			continue
		_sparks += 1
		_spark_at = s.pos
		if s.left <= 0:
			s.life = 0.0
			return
		s.left -= 1
		s.vel[axis] = -s.vel[axis]
	var enemy: int = 1 - s.owner
	if _down[enemy] <= 0.0 and s.pos.distance_to(_pos[enemy]) < RADIUS + SHOT_RADIUS:
		s.life = 0.0
		_hit(enemy)


## Dvě střely proti sobě se zničí.
func _clash() -> void:
	for a in _shots:
		for b in _shots:
			if a.owner < b.owner and a.life > 0.0 and b.life > 0.0 and a.pos.distance_to(b.pos) < SHOT_RADIUS * 2.5:
				a.life = 0.0
				b.life = 0.0
				_sparks += 1
				_spark_at = a.pos


func _hit(p: int) -> void:
	if _down[p] > 0.0 or _safe[p] > 0.0 or not _rounds.playing():
		return
	_hits[p] += 1
	_hit_at[p] = _pos[p]
	_down[p] = DOWN_SECONDS
	_speed[p] = 0.0
	_rounds.add(1 - p)
	if _rounds.scores[1 - p] >= NEED:
		_rounds.finish()


## Náhodné z políček, kam to má soupeř daleko a nevidí na ně.
func _respawn(p: int) -> void:
	_down[p] = 0.0
	_safe[p] = SAFE_SECONDS
	_reload[p] = 0.0
	var enemy := _pos[1 - p]
	var far := _maze.distances(Vector2i(enemy))
	var cells: Array = far.keys().filter(func(c: Vector2i) -> bool: return _center(c).distance_to(enemy) > 5.0)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return far[a] > far[b])
	var hidden: Array = cells.slice(0, 30).filter(func(c: Vector2i) -> bool: return not _maze.sees(_center(c), enemy))
	if hidden.is_empty():
		hidden = cells
	_pos[p] = _center(hidden[rng.randi() % hidden.size()])
	_facing[p] = (Vector2(TankMaze.SIZE) * 0.5 - _pos[p]).normalized()


static func _center(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.5)


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.need = NEED
	v.charge = _reload.map(func(r: float) -> float: return 1.0 - r / RELOAD)
	v.bounce = _bounce() if v.phase == "hra" else 0
	v.hits = _hits.duplicate()
	v.down = _down.map(func(d: float) -> bool: return d > 0.0)
	v.safe = _safe.map(func(s: float) -> bool: return s > 0.0)
	if who != PC:
		return v
	v.walls = _maze.walls if _maze else {}
	v.pos = _pos.duplicate()
	v.facing = _facing.duplicate()
	v.speed = _speed.duplicate()
	v.fired = _fired.duplicate()
	v.hit_at = _hit_at.duplicate()
	v.sparks = _sparks
	v.spark_at = _spark_at
	v.shots = _shots.map(func(s: Dictionary) -> Dictionary:
		return {id = s.id, owner = s.owner, pos = s.pos, vel = s.vel, left = s.left})
	return v


func result() -> Dictionary:
	return _rounds.result()
