extends Minigame
## Koulovaná přes příkop. Podržení tlačítka posouvá místo dopadu, puštění hází. První na pět zásahů,
## nebo víc zásahů po 50 s. Barikády se rozpadají a sníh se nabírá na hromadách.
##
## Hod míří na soupeře, páka do strany ho ohne. Běžícího soupeře tedy trefí jen ten, kdo hodí před něj.
##
## Vstup: {x, y} páka, {hold = true | false} stisk a puštění, {calm = true} nová obrazovka telefonu.
## Pohled: Rounds.view(), need, hits, over. Telefon navíc snow, charge, gather, dazed.
## PC navíc pos, vel, facing, snow, gather, dazed, safe, aim [místo dopadu nebo null], blocks, piles,
## balls [{id, owner, pos, height, target, done}] a počítadla thrown, splats se splat_at, falls s fall_at.

const NEED := 5
const SECONDS := 50.0
const SHOW_SECONDS := 3.0

const RADIUS := 0.42
const RUN := 4.2
const RUN_AIMING := 0.42
const GRIP := 14.0

const NEAR := 2.6
const FAR := 13.6
const CHARGE_SECONDS := 1.05
## O kolik páka do strany ohne hod.
const BEND := 0.42

const HAND := 0.9
const BALL := 0.17
## Let trvá FLIGHT a za každý metr FLIGHT_MORE navíc.
const FLIGHT := 0.26
const FLIGHT_MORE := 0.036
const BODY_HEIGHT := 1.2
const SPLASH := 0.72

const BLOCK_HEIGHT := 0.95
const BLOCK_HP := 2

const CARRY := 3
const GATHER := 0.6
const GATHER_REACH := 0.85
const PILE := 4
## Za jak dlouho na hromadě přibude jedna koule.
const SNOWING := 4.0

const DAZE_SECONDS := 0.45
const SAFE_SECONDS := 1.5
const KNOCK := 5.0

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _pos: Array[Vector2] = [Vector2(-5.8, 0.0), Vector2(5.8, 0.0)]
var _vel: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _held: Array[bool] = [false, false]
## Záporný nápřah znamená, že se nenapřahuje.
var _charge: Array[float] = [-1.0, -1.0]
var _snow: Array[int] = [CARRY, CARRY]
var _gather: Array[float] = [0.0, 0.0]
var _daze: Array[float] = [0.0, 0.0]
var _safe: Array[float] = [0.0, 0.0]
var _blocks: Array[int] = []
var _piles: Array[int] = []
var _snowing: Array[float] = []
var _balls: Array[Dictionary] = []
var _next_id := 0

var _thrown: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _splats := 0
var _splat_at := Vector3.ZERO
var _falls := 0
var _fall_at := Vector2.ZERO


func info() -> Dictionary:
	return {id = "koulovacka", title = "Koulovaná", kind = "duel", controls = ["joystick", "podrzeni"], landscape = true,
			rules = "Čím déle držíš, tím dál hodíš. Sníh dochází, další je na hromadách. Hraje se na pět zásahů."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for i in KoulovackaYard.BLOCKS.size():
		_blocks.append(BLOCK_HP)
	for i in KoulovackaYard.PILES.size():
		_piles.append(PILE)
		_snowing.append(0.0)


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	if data.get("calm") is bool and data.calm:
		_held[player] = false
		_charge[player] = -1.0
	var hold: Variant = data.get("hold")
	if not hold is bool:
		return
	if hold and not _held[player]:
		if _rounds.playing() and _snow[player] > 0 and _daze[player] <= 0.0:
			_charge[player] = 0.0
	elif not hold and _held[player] and _charge[player] >= 0.0:
		_throw(player)
	_held[player] = hold


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 1.0 / 30.0))
		delta -= 1.0 / 30.0


func _advance(delta: float) -> void:
	_rounds.tick(delta)
	if not _rounds.playing():
		_vel = [Vector2.ZERO, Vector2.ZERO]
		_charge = [-1.0, -1.0]
		return
	for i in _piles.size():
		_snowing[i] = _snowing[i] + delta if _piles[i] < PILE else 0.0
		if _snowing[i] >= SNOWING:
			_snowing[i] = 0.0
			_piles[i] += 1
	for p in 2:
		_daze[p] = maxf(0.0, _daze[p] - delta)
		_safe[p] = maxf(0.0, _safe[p] - delta)
		_move(p, delta)
		_pick_up(p, delta)
		if _charge[p] >= 0.0:
			_charge[p] = minf(1.0, _charge[p] + delta / CHARGE_SECONDS)
	_fly(delta)


func _move(p: int, delta: float) -> void:
	var speed := RUN * (1.0 + handicap[p]) * (RUN_AIMING if _charge[p] >= 0.0 else 1.0)
	var goal := _way[p] * speed if _daze[p] <= 0.0 else Vector2.ZERO
	_vel[p] = _vel[p].lerp(goal, 1.0 - exp(-GRIP * (0.35 if _daze[p] > 0.0 else 1.0) * delta))
	var from := _pos[p]
	var at := KoulovackaYard.push_out(from + _vel[p] * delta, RADIUS, _blocks)
	_pos[p] = KoulovackaYard.push_out(KoulovackaYard.keep_inside(at, RADIUS, p), RADIUS, _blocks)
	if _charge[p] >= 0.0:
		_facing[p] = _aim_way(p)
	elif _way[p].length() > 0.1:
		_facing[p] = _way[p].normalized()


func _pick_up(p: int, delta: float) -> void:
	var pile := -1
	for i in _piles.size():
		if _piles[i] > 0 and _pos[p].distance_to(KoulovackaYard.PILES[i]) < GATHER_REACH:
			pile = i
	if pile < 0 or _snow[p] >= CARRY or _daze[p] > 0.0 or _charge[p] >= 0.0:
		_gather[p] = 0.0
		return
	_gather[p] += delta / GATHER * (1.0 + handicap[p])
	if _gather[p] >= 1.0:
		_gather[p] = 0.0
		_piles[pile] -= 1
		_snow[p] += 1


# --- Hod ---

func _aim_way(p: int) -> Vector2:
	var to := (_pos[1 - p] - _pos[p]).normalized()
	return to.rotated(clampf(to.cross(_way[p]), -1.0, 1.0) * BEND)


func _aim(p: int) -> Vector2:
	return _pos[p] + _aim_way(p) * lerpf(NEAR, FAR, _charge[p])


func _throw(p: int) -> void:
	_throw_to(p, _aim(p))


func _throw_to(p: int, target: Vector2) -> void:
	var far := _pos[p].distance_to(target)
	_charge[p] = -1.0
	_snow[p] -= 1
	_thrown[p] += 1
	_facing[p] = (target - _pos[p]).normalized()
	_balls.append({id = _next_id, owner = p, from = _pos[p], target = target, done = 0.0,
			seconds = FLIGHT + FLIGHT_MORE * far, arc = 0.35 + 0.11 * far, alive = true})
	_next_id += 1


static func _ball_at(b: Dictionary) -> Vector3:
	var at: Vector2 = b.from.lerp(b.target, b.done)
	return Vector3(at.x, HAND * (1.0 - b.done) + 4.0 * b.arc * b.done * (1.0 - b.done), at.y)


func _fly(delta: float) -> void:
	for b in _balls:
		var steps := ceili(b.from.distance_to(b.target) * delta / b.seconds / 0.15)
		for i in steps:
			b.done = minf(1.0, b.done + delta / b.seconds / steps)
			_touch(b)
			if not b.alive:
				break
	_balls = _balls.filter(func(b: Dictionary) -> bool: return b.alive)


func _touch(b: Dictionary) -> void:
	var at := _ball_at(b)
	var spot := Vector2(at.x, at.z)
	var enemy: int = 1 - b.owner
	var gap := spot.distance_to(_pos[enemy])
	if at.y < BODY_HEIGHT and gap < RADIUS + BALL:
		_splat(b, at)
		_hit(enemy, b.target - b.from)
		return
	var block := KoulovackaYard.block_at(spot, BALL * 0.5, _blocks) if at.y < BLOCK_HEIGHT and b.done > 0.3 else -1
	if block >= 0:
		_splat(b, at)
		_crumble(block)
		return
	if b.done >= 1.0:
		_splat(b, at)
		if gap < SPLASH:
			_hit(enemy, b.target - b.from)
		var near := KoulovackaYard.block_at(spot, SPLASH * 0.7, _blocks)
		if near >= 0:
			_crumble(near)


func _crumble(block: int) -> void:
	_blocks[block] -= 1
	if _blocks[block] == 0:
		_falls += 1
		_fall_at = KoulovackaYard.BLOCKS[block]


func _splat(b: Dictionary, at: Vector3) -> void:
	b.alive = false
	_splats += 1
	_splat_at = at


func _hit(p: int, way: Vector2) -> void:
	if _safe[p] > 0.0 or not _rounds.playing():
		return
	_hits[p] += 1
	_daze[p] = DAZE_SECONDS
	_safe[p] = SAFE_SECONDS
	_charge[p] = -1.0
	_vel[p] = way.normalized() * KNOCK
	_rounds.add(1 - p)
	if _rounds.scores[1 - p] >= NEED:
		_rounds.finish()


# --- Pohledy ---

func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.need = NEED
	v.hits = _hits.duplicate()
	v.over = v.phase in ["ukaz", "konec"]
	if who != PC:
		v.merge({snow = _snow[who], charge = _charge[who], gather = _gather[who], dazed = _daze[who] > 0.0})
		return v
	v.merge({pos = _pos.duplicate(), vel = _vel.duplicate(), facing = _facing.duplicate(), snow = _snow.duplicate(), gather = _gather.duplicate(),
			dazed = _daze.map(func(d: float) -> bool: return d > 0.0), safe = _safe.map(func(s: float) -> bool: return s > 0.0),
			aim = range(2).map(func(p: int) -> Variant: return _aim(p) if _charge[p] >= 0.0 else null), charge = _charge.duplicate(),
			blocks = _blocks.duplicate(), piles = _piles.duplicate(), thrown = _thrown.duplicate(),
			splats = _splats, splat_at = _splat_at, falls = _falls, fall_at = _fall_at,
			balls = _balls.map(func(b: Dictionary) -> Dictionary:
				var at := _ball_at(b)
				return {id = b.id, owner = b.owner, pos = Vector2(at.x, at.z), height = at.y, target = b.target, done = b.done})})
	return v


func result() -> Dictionary:
	return _rounds.result()
