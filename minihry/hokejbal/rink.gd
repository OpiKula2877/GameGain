class_name HokejbalRink
extends Arena
## Hřiště s kulatými rohy, dvěma brankami a míčkem, který se lehce lepí na hokejku.
## Hráče posouvá Arena, míček se počítá ve stejném pevném kroku tady.

const HALF := Vector2(7.5, 3.9)
const CORNER := 2.0
## Polovina šířky branky, její hloubka a poloměr popelnice, která dělá tyč.
const MOUTH := 1.2
const DEPTH := 0.95
const POST := 0.34
const RUNNER := 0.5
const BALL := 0.2
const DRAG := 5.0

## Jak daleko před hráčem je čepel a na jakou vzdálenost míček chytí.
const REACH := 0.92
const CATCH := 0.62
const POKE := 0.42
## Rychlejší střelu hokejka nezastaví, jen tělo.
const CATCH_SPEED := 12.0
const TURN := 13.0
const BALL_DRAG := 0.75
const BALL_BOUNCE := 0.72

var runners: Array[Arena.Body] = []
var facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## Hráč se zpomaleným otáčením, když napřahuje.
var aiming: Array[bool] = [false, false]
## Kdo má míček, −1 nikdo.
var owner := -1
var ball := Vector2.ZERO
var ball_vel := Vector2.ZERO
## Jak dlouho ještě hráč nemůže míček chytit.
var miss: Array[float] = [0.0, 0.0]
## Čerstvě chycený míček nejde hned vypíchnout, jinak by jen lítal sem a tam.
var safe := 0.0
## Čí branka právě dostala gól, −1 žádná.
var goal := -1
var bounces := 0
var saves := 0

var _random: RandomNumberGenerator


func _init(random: RandomNumberGenerator) -> void:
	_random = random
	_half = HALF
	solid = ["vlevo", "vpravo", "nahore", "dole"]
	bounce = 0.35
	for p in 2:
		runners.append(add(Vector2.ZERO, RUNNER))
		runners[p].drag = DRAG
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			add(Vector2(x * HALF.x, y * (MOUTH + POST)), POST).fixed = true


## Míček leží uprostřed, nebo blíž k tomu, kdo dostal gól (to_player).
func kick_off(distance: float, to_player := -1) -> void:
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		runners[p].pos = Vector2(side * distance, 0)
		runners[p].vel = Vector2.ZERO
		runners[p].push = Vector2.ZERO
		facing[p] = Vector2(-side, 0)
		aiming[p] = false
		miss[p] = 0.0
	owner = -1
	ball = Vector2.ZERO if to_player < 0 else Vector2(-1.3 if to_player == 0 else 1.3, 0)
	ball_vel = Vector2.ZERO
	goal = -1
	safe = 0.0


func stick(p: int) -> Vector2:
	return runners[p].pos + facing[p] * REACH


func shoot(p: int, speed: float) -> void:
	_let_go(0.35)
	ball_vel = facing[p] * speed + runners[p].vel * 0.25


## Vyrazí míček hráči, který ho má.
func knock(p: int, speed: Vector2) -> void:
	if owner == p:
		_let_go(0.8)
		ball_vel = speed.rotated(_random.randf_range(-0.5, 0.5))


func shown_ball() -> Vector2:
	return ball + ball_vel * _rest


func _let_go(pause: float) -> void:
	miss[owner] = pause
	owner = -1


func _step(hits: Array) -> void:
	super(hits)
	safe = maxf(0.0, safe - STEP)
	for p in 2:
		miss[p] = maxf(0.0, miss[p] - STEP)
		if way[p].length() > 0.1:
			var turn := TURN * (0.45 if aiming[p] else 1.0) * STEP
			facing[p] = facing[p].rotated(clampf(facing[p].angle_to(way[p]), -turn, turn))
	if goal >= 0:
		_settle_in_net()
	elif owner >= 0:
		_carry()
	else:
		_roll()
	if goal < 0 and absf(ball.x) > HALF.x + BALL and absf(ball.y) < MOUTH:
		goal = 0 if ball.x < 0.0 else 1
		owner = -1


func _carry() -> void:
	var goal_at := stick(owner)
	ball_vel = runners[owner].vel + (goal_at - ball) * 16.0
	ball += ball_vel * STEP
	_keep_ball_in(false)
	if ball.distance_to(goal_at) > 1.1:
		_let_go(0.3)
		return
	var other := 1 - owner
	if safe <= 0.0 and miss[other] <= 0.0 and stick(other).distance_to(ball) < POKE:
		_let_go(0.45)
		miss[other] = 0.1
		ball_vel = facing[other].rotated(_random.randf_range(-0.7, 0.7)) * 4.5


func _roll() -> void:
	ball_vel *= exp(-BALL_DRAG * STEP)
	ball += ball_vel * STEP
	_keep_ball_in(true)
	for p in 2:
		_hit_body(p)
	_try_catch()


func _try_catch() -> void:
	var far: Array[float] = [INF, INF]
	for p in 2:
		var gap := minf(stick(p).distance_to(ball), runners[p].pos.distance_to(ball) - 0.25)
		if miss[p] <= 0.0 and gap < CATCH and (ball_vel - runners[p].vel).length() < CATCH_SPEED:
			far[p] = gap
	if far[0] == INF and far[1] == INF:
		return
	if absf(far[0] - far[1]) < 0.04:
		# Oba naráz: míček vystřelí do strany a běží se znovu.
		ball_vel = Vector2(_random.randf_range(-2.0, 2.0), 6.5 if _random.randf() < 0.5 else -6.5)
		miss = [0.25, 0.25] as Array[float]
		return
	owner = 0 if far[0] < far[1] else 1
	safe = 0.45


## Střela, která trefí tělo, se odrazí. Střelce jeho vlastní míček nezdrží.
func _hit_body(p: int) -> void:
	var gap := ball - runners[p].pos
	if miss[p] > 0.0 or gap.length() > RUNNER + BALL or gap.length() < 0.01:
		return
	var out := gap.normalized()
	var closing := (runners[p].vel - ball_vel).dot(out)
	ball = runners[p].pos + out * (RUNNER + BALL)
	if closing <= 0.0:
		return
	ball_vel += out * closing * 1.4
	if closing > CATCH_SPEED * 0.8:
		saves += 1


# --- Mantinely ---

func _keep_inside(b: Body, _hits: Array) -> void:
	var out := _over(b.pos, b.radius)
	if out == Vector2.ZERO:
		return
	b.pos -= out
	var inward := -out.normalized()
	b.vel += inward * maxf(0.0, -b.vel.dot(inward)) * (1.0 + bounce)


## O kolik a kterým směrem je kruh za mantinelem s kulatým rohem.
func _over(at: Vector2, radius: float) -> Vector2:
	var corner := HALF - Vector2.ONE * CORNER
	var beyond := at.abs() - corner
	var signs := Vector2(signf(at.x), signf(at.y))
	if beyond.x > 0.0 and beyond.y > 0.0:
		var depth := beyond.length() - (CORNER - radius)
		return beyond.normalized() * signs * depth if depth > 0.0 else Vector2.ZERO
	var room := HALF - Vector2.ONE * radius
	if absf(at.x) > room.x:
		return Vector2((absf(at.x) - room.x) * signs.x, 0)
	if absf(at.y) > room.y:
		return Vector2(0, (absf(at.y) - room.y) * signs.y)
	return Vector2.ZERO


func _keep_ball_in(springy: bool) -> void:
	for b in bodies:
		if b.fixed and ball.distance_to(b.pos) < b.radius + BALL:
			var out := (ball - b.pos).normalized()
			ball = b.pos + out * (b.radius + BALL)
			_bounce_ball(out, springy)
	# V ústí branky mantinel není, tam ho drží jen tyče.
	if absf(ball.y) < MOUTH and absf(ball.x) > HALF.x - BALL * 2.0:
		return
	var over := _over(ball, BALL)
	if over != Vector2.ZERO:
		ball -= over
		_bounce_ball(-over.normalized(), springy)


func _bounce_ball(out: Vector2, springy: bool) -> void:
	var speed := -ball_vel.dot(out)
	if speed <= 0.0:
		return
	ball_vel += out * speed * (1.0 + (BALL_BOUNCE if springy else 0.0))
	if springy and speed > 3.0:
		bounces += 1


## Po gólu míček doběhne do sítě a zůstane v ní ležet.
func _settle_in_net() -> void:
	var side := -1.0 if goal == 0 else 1.0
	ball_vel *= exp(-5.0 * STEP)
	ball += ball_vel * STEP
	ball.x = side * clampf(absf(ball.x), HALF.x + BALL, HALF.x + DEPTH - BALL)
	ball.y = clampf(ball.y, -MOUTH + BALL, MOUTH - BALL)
