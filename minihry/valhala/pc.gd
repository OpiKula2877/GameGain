extends SceneScreen
## Závod po létajících schodech k zlaté bráně. Kdo doběhne první, tomu se otevře a za ní čeká obří brko.

const Logic := preload("res://minihry/valhala/logic.gd")
const SIZE := 0.95
## Kolik stupňů na výšku smí zabrat oba hráči naráz.
const SPAN := 31.0
## Od kolika schodů rozdílu mají figurky nad hlavou šipku.
const FAR := 9.0
## Kdy po otevření brány přijde nápis, dřív by zakryl brko.
const VERDICT_AFTER := 2.6

var _stairs: SkyStairs
var _gate: ValhallaGate
var _marks: Array[Node3D] = []
var _view := {}
var _steps := ""
## Kolik schodů má figurka na obrazovce za sebou, dohání skutečnost.
var _climbed: Array[float] = [0.0, 0.0]
var _eye_at := Vector3.ZERO
var _aim_at := Vector3.ZERO
var _filming := false
var _since_gate := -1.0


func _build() -> void:
	world.add_child(ValhallaSky.new())
	_stairs = SkyStairs.new(_random)
	world.add_child(_stairs)
	_gate = ValhallaGate.new()
	_gate.position = SkyStairs.GATE
	world.add_child(_gate)
	for p in 2:
		actor(p, SkyStairs.place(p, "", 0), 0.0, SIZE)
		var mark := Shapes.add(world, Shapes.cone(0.0, 0.16, 0.3), Ui.PLAYER[p], Vector3.ZERO, Vector3.ZERO, 1.4)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = false
		_marks.append(mark)
	_seat_fans()
	title("")


## Diváci postávají na mracích podél schodů.
func _seat_fans() -> void:
	var places: Array[Vector3] = []
	for spec: Array in [[-1.0, 1], [1.0, 3], [-1.0, 5], [1.0, 8]]:
		var k: float = spec[1] * Logic.PER_FLOOR
		places.append(Vector3(spec[0] * 4.4, k * SkyStairs.RISE + 0.1, -k * SkyStairs.RUN))
	for at in places:
		Look.shadowless(Look.add(world, "valhala_mrak", at + Vector3(0, -0.75, -0.1), 0.0, 0.75))
	crowd(places, 0.0, 1.05)
	for f in fans:
		f.rotation.y = -signf(f.position.x) * 0.7


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		_begin(view)
	countdown(view.ready_in, "KLEPEJ!")
	clock(-1.0 if view.over or view.ready_in > 0.0 else view.left, Logic.SECONDS)
	for p in 2:
		corner(p, "%d. schod z %d" % [view.at[p], Logic.STEPS] if view.at[p] < Logic.STEPS else "Nahoře!")
		if news("falls%d" % p, view.falls[p]):
			_tumble(p)
		elif view.stun[p] <= 0.0 and pawns[p].down:
			pawns[p].rise()
	if view.over and view.gate < 0:
		_time_up(-1 if view.at[0] == view.at[1] else (0 if view.at[0] > view.at[1] else 1), first)
	elif view.gate >= 0 and _since_gate < 0.0:
		_open_gate(view.gate)


## Scéna se po výpadku staví i uprostřed závodu, proto figurky rovnou stojí, kde mají.
func _begin(view: Dictionary) -> void:
	_steps = view.steps
	_stairs.lay(_steps)
	for p in 2:
		_climbed[p] = view.at[p]
		pawns[p].position = SkyStairs.between(p, _steps, _climbed[p])
		if view.stun[p] > 0.0:
			pawns[p].fall()
	_aim()
	if view.ready_in > 0.3:
		_eye_at = Vector3(5.5, 6.5, 15.0)
		_aim_at = Vector3(0, 7.0, -18.0)
	look(_eye_at, _aim_at)
	if view.gate >= 0:
		_since_gate = VERDICT_AFTER
		_filming = true
		_gate.open_now()
		pawns[view.gate].position = SkyStairs.WINNER
		var close := _closing_shot()
		look(close[0], close[1])


func _closing_shot() -> Array[Vector3]:
	return [SkyStairs.GATE + Vector3(0, 2.0, 10.2), SkyStairs.GATE + Vector3(0, 2.45, 0)]


func _open_gate(_winner: int) -> void:
	_since_gate = 0.0
	_filming = true
	var close := _closing_shot()
	travel(close[0], close[1], 1.0)
	_gate.open()
	cheer(3.0)


## Čas vypršel. Kamera sjede k tomu, kdo je výš, nápis by ho jinak zakryl.
func _time_up(winner: int, at_once: bool) -> void:
	present({winner = winner})
	if winner < 0 or _filming:
		return
	_filming = true
	var spot := SkyStairs.place(winner, _steps, _view.at[winner])
	travel(spot + Vector3(0, 1.7, 5.4), spot + Vector3(0, 1.1, 0), 0.01 if at_once else 0.9)


func _tumble(p: int) -> void:
	pawns[p].fall()
	pop(pawns[p].position + Vector3(0, 1.3, 0.3), ["AU!", "ŽUCH!", "KŘUP!"][_random.randi() % 3], Ui.PLAYER[p], 0.45)
	Look.burst(world, pawns[p].position + Vector3(0, 0.1, 0.2), [Color("dbe8f7"), Color("9fb0cc")] as Array[Color], 26, 2.6, 0.1, false, 0.8)
	shake(0.35)


# --- Pohyb ---

func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		_climb(p, delta)
	_point_out()
	if _since_gate >= 0.0:
		_since_gate += delta
		if _since_gate >= VERDICT_AFTER:
			present({winner = _view.gate})
	if not _filming:
		var before := [_eye_at, _aim_at]
		_aim()
		var speed := 2.6 if _view.ready_in > 0.0 else 6.0
		_eye_at = Smooth.vec(before[0], _eye_at, speed, delta)
		_aim_at = Smooth.vec(before[1], _aim_at, speed, delta)
		look(_eye_at, _aim_at)


func _climb(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var goal: float = _view.at[p]
	var gap := absf(goal - _climbed[p])
	_climbed[p] = move_toward(_climbed[p], goal, delta * maxf(7.0, gap * 9.0))
	if p == _view.gate and _climbed[p] >= SkyStairs.COUNT:
		_finish(pawn, delta)
		return
	pawn.position = SkyStairs.between(p, _steps, _climbed[p])
	pawn.stride(3.2 if gap > 0.01 and not pawn.down else 0.0, delta)
	if _view.ready_in > 0.5 or pawn.down or _view.over:
		pawn.face(Vector2(0, 1), delta, 9.0)
		return
	# Natočením ukazuje, na kterou stranu se právě chystá, a přitom je mu vidět do tváře.
	pawn.face(Vector2(SkyStairs.side_at(_steps, mini(int(goal) + 1, SkyStairs.COUNT - 1)) * 1.5, -0.8), delta, 14.0)


## Vítěz přeběhne nádvoří a otočí se k divákovi.
func _finish(pawn: Pawn, delta: float) -> void:
	var rest := SkyStairs.WINNER - pawn.position
	if rest.length() > 0.05:
		pawn.position += rest.limit_length(4.5 * delta)
		pawn.stride(3.0, delta)
		pawn.face(Vector2(rest.x, rest.z), delta)
		return
	pawn.stride(0.0, delta)
	pawn.face(Vector2(0, 1), delta, 8.0)


## Když se hráči rozejdou, má každý nad hlavou šipku stejně velkou zblízka i z dálky.
func _point_out() -> void:
	var far := absf(_climbed[0] - _climbed[1]) > FAR and not _filming
	for p in 2:
		_marks[p].visible = far
		if far:
			var k := maxf(1.0, _eye_at.distance_to(pawns[p].position) / 7.0)
			_marks[p].scale = Vector3.ONE * k
			_marks[p].position = pawns[p].position + Vector3(0, 1.45 + 0.25 * k + 0.07 * k * sin(_age * 6.0), 0)


## Kamera jde za posledním a couvá, dokud se do záběru nevejde i první.
func _aim() -> void:
	var last := 0 if _climbed[0] <= _climbed[1] else 1
	var low := SkyStairs.place(last, _steps, 0).lerp(SkyStairs.TOP, _climbed[last] / SkyStairs.COUNT)
	var high := Vector3.ZERO.lerp(SkyStairs.TOP, _climbed[1 - last] / SkyStairs.COUNT)
	var back := 5.4
	var up := 0.0
	var down := 0.0
	for i in 40:
		_eye_at = Vector3(0, low.y + 1.75 + 0.05 * back, low.z + back)
		down = rad_to_deg(atan2(_eye_at.y - low.y + 0.35, back))
		up = rad_to_deg(atan2(high.y + 1.7 - _eye_at.y, _eye_at.z - high.z))
		if down + up <= SPAN:
			break
		back += 0.4
	# Poslední stojí dole u kraje, ať je nahoře místo na prvního, bránu a hodiny.
	var pitch := deg_to_rad(18.0 - down)
	_aim_at = _eye_at + Vector3(0, sin(pitch), -cos(pitch)) * 8.0
