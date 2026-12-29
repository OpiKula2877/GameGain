extends Minigame
## Sekačky: dva traktůrky na jedné louce. Posekaný pruh patří tomu, kdo přes něj jel naposledy.
##
## Vstup: {x, y} joystick, traktůrek se za ním stáčí a zrychluje podle výchylky.
## Pohled: Rounds.view(), scores jsou posekaná políčka, share podíl louky v procentech, bumps počet nárazů.
## PC navíc lawn (PackedByteArray po řádcích, 0 neposekáno, 1 a 2 hráč), pos, facing, speed.

const SECONDS := 40.0
const SHOW_SECONDS := 3.2
const CELL := 0.25
const CELLS := Vector2i(52, 30)
const SIZE := Vector2(CELLS) * CELL
const RADIUS := 0.62
## Poloměr žacího ústrojí.
const BLADE := 0.52
const SPEED := 3.3
const DRAG := 4.5
const TURN := 3.6
## Trpaslíci, které nikdo neuklidil.
const GNOMES: Array[Vector2] = [Vector2(-2.6, -1.5), Vector2(2.6, -1.5), Vector2(0, 1.7)]
const GNOME := 0.36

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _arena := Arena.rect(SIZE, true)
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var _lawn := PackedByteArray()
var _bumps: Array[int] = [0, 0]


func info() -> Dictionary:
	return {id = "sekacky", title = "Sekačky", kind = "duel", controls = ["joystick"], landscape = true, maps = ["kopec"],
			rules = "Posekej víc louky než soupeř. Co je jeho, se dá přesekat."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_lawn.resize(CELLS.x * CELLS.y)
	_arena.bounce = 0.5
	for p in 2:
		var b := _arena.add(Vector2(-4.8 if p == 0 else 4.8, 0), RADIUS)
		b.drag = DRAG
	for at in GNOMES:
		_arena.add(at, GNOME).fixed = true


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	_rounds.tick(delta)
	for p in 2:
		_steer(p, delta if _rounds.playing() else 0.0)
	if not _rounds.playing():
		return
	for hit: Dictionary in _arena.tick(delta):
		for p in 2:
			if (hit.a == _arena.bodies[p] or hit.b == _arena.bodies[p]) and hit.power > 1.2:
				_bumps[p] += 1
	# Kdo seče první, střídá se náhodou, na sporném políčku tak nikdo nemá výhodu.
	var first := rng.randi() % 2
	_mow(first)
	_mow(1 - first)


func _steer(p: int, delta: float) -> void:
	var b := _arena.bodies[p]
	var tilt := _way[p].length()
	if delta <= 0.0 or tilt < 0.1:
		b.push = Vector2.ZERO
		return
	var turn := _facing[p].angle_to(_way[p])
	_facing[p] = _facing[p].rotated(clampf(turn, -TURN * delta, TURN * delta)).normalized()
	b.push = _facing[p] * SPEED * DRAG * tilt * (1.0 + handicap[p])


func _mow(p: int) -> void:
	var at := (_arena.bodies[p].pos + SIZE / 2.0) / CELL
	var reach := BLADE / CELL
	for y in range(maxi(0, floori(at.y - reach)), mini(CELLS.y, ceili(at.y + reach))):
		for x in range(maxi(0, floori(at.x - reach)), mini(CELLS.x, ceili(at.x + reach))):
			if Vector2(x + 0.5, y + 0.5).distance_to(at) > reach:
				continue
			var i := y * CELLS.x + x
			var owner := _lawn[i] - 1
			if owner == p:
				continue
			_lawn[i] = p + 1
			_rounds.add(p)
			if owner >= 0:
				_rounds.add(owner, -1)


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.share = _rounds.scores.map(func(s: int) -> int: return roundi(s * 100.0 / _lawn.size()))
	v.bumps = _bumps.duplicate()
	if who != PC:
		return v
	# Kopie, protože pole se předávají odkazem a scéna podle rozdílu pozná, že má překreslit louku.
	v.lawn = _lawn.duplicate()
	v.pos = [_arena.shown(_arena.bodies[0]), _arena.shown(_arena.bodies[1])]
	v.facing = _facing.duplicate()
	v.speed = [_arena.bodies[0].vel.length(), _arena.bodies[1].vel.length()]
	return v


func result() -> Dictionary:
	return _rounds.result()
