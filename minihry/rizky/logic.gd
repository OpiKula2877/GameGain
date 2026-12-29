extends Minigame
## Řízky ve vzduchu: jídlo létá, oba ho krájejí tahem na telefonu. Budík se krájet nemá.
##
## Oběma letí to samé. Telefon si polohu počítá sám funkcí place() a posílá čísla zasažených kusů.
## Vstup: {cut = [id, …]} jeden tah.
## Pohled: ready_in, left, scores, stun, over, na telefonu flying [{id, kind, x, vx, vy, age}].
## PC má flying jako dvojici seznamů a cuts [{id, owner, kind, at, points, combo}] z poslední chvíle.

const READY := 1.5
const SECONDS := 30.0
const SHOW_SECONDS := 2.6
const GRAVITY := 2.0
const POINTS := {rizek = 1, klobasa = 1, cibule = 1, buchta = 3, budik = -3}
const COMBO := 3
const COMBO_BONUS := 2
const STUN := 1.5
const CUT_SECONDS := 0.8
## Jak dlouho po dopadu se ještě uzná tah, který letěl po síti. Kus už není vidět.
const LATE := 0.25
## Nejvíc tahů naráz a za sekundu, rychleji prstem krájet nejde.
const STROKES := 3.0
const STROKES_PER_SECOND := 8.0

var _time := -READY
var _flying: Array[Array] = [[], []]
var _cuts: Array[Dictionary] = []
var _scores: Array[int] = [0, 0]
var _stun: Array[float] = [0.0, 0.0]
var _strokes: Array[float] = [STROKES, STROKES]
var _next_in := 0.3
var _next_id := 0
var _waves := 0
var _over := -1.0


func info() -> Dictionary:
	return {id = "rizky", title = "Řízky ve vzduchu", kind = "duel", controls = ["tah"],
			rules = "Krájej jídlo tahem prstu, tři kusy naráz dávají víc. Budík nech být."}


## Místo kusu na ploše 0 až 1. Osa y míří nahoru, nula je dolní okraj.
static func place(piece: Dictionary) -> Vector2:
	var t: float = piece.age
	return Vector2(piece.x + piece.vx * t, piece.vy * t - GRAVITY * t * t * 0.5)


func handle_input(player: int, data: Dictionary) -> void:
	var cut: Variant = data.get("cut")
	if not cut is Array or cut.size() > 12 or _time < 0.0 or _over >= 0.0 or _stun[player] > 0.0:
		return
	if cut.is_empty() or _strokes[player] < 1.0:
		return
	_strokes[player] -= 1.0
	var hits: Array = _flying[player].filter(func(f: Dictionary) -> bool: return cut.has(f.id))
	if hits.is_empty():
		return
	var points := 0
	for f: Dictionary in hits:
		points += POINTS[f.kind]
		if f.kind == "budik":
			_stun[player] = STUN * (1.0 - handicap[player])
	var combo: bool = hits.size() >= COMBO and _stun[player] <= 0.0
	points += COMBO_BONUS if combo else 0
	_scores[player] = maxi(0, _scores[player] + points)
	for f: Dictionary in hits:
		_cuts.append({id = f.id, owner = player, kind = f.kind, at = place(f).max(Vector2.ZERO), points = POINTS[f.kind],
				combo = combo, age = 0.0})
	_flying[player] = _flying[player].filter(func(f: Dictionary) -> bool: return not hits.has(f))


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	if _time < 0.0:
		return
	for p in 2:
		_stun[p] = maxf(0.0, _stun[p] - delta)
		_strokes[p] = minf(STROKES, _strokes[p] + delta * STROKES_PER_SECOND)
		for f: Dictionary in _flying[p]:
			f.age += delta
		_flying[p] = _flying[p].filter(func(f: Dictionary) -> bool: return _in_reach(f))
	for c in _cuts:
		c.age += delta
	_cuts = _cuts.filter(func(c: Dictionary) -> bool: return c.age < CUT_SECONDS)
	_next_in -= delta
	if _next_in <= 0.0 and _time < SECONDS - 1.0:
		_throw()
	if _time >= SECONDS:
		_over = 0.0


func view_for(who: int) -> Dictionary:
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			scores = _scores.duplicate(), stun = _stun.duplicate(), over = _over >= 0.0}
	v.flying = [_in_air(0), _in_air(1)] if who == PC else _in_air(who)
	if who == PC:
		v.cuts = _cuts
	return v


func _in_air(player: int) -> Array:
	return _flying[player].filter(func(f: Dictionary) -> bool: return place(f).y > 0.0).duplicate(true)


## Letí, nebo spadl teprve před chvilkou.
static func _in_reach(f: Dictionary) -> bool:
	return place({x = 0.0, vx = 0.0, vy = f.vy, age = f.age - LATE}).y > 0.0 or f.age < LATE


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	return {winner = -1 if _scores[0] == _scores[1] else (0 if _scores[0] > _scores[1] else 1)}


## Jedna vlna, každá třetí je hromadná.
func _throw() -> void:
	_waves += 1
	_next_in = lerpf(1.55, 1.05, _time / SECONDS)
	var count := rng.randi_range(3, 4) if _waves % 3 == 0 else rng.randi_range(1, 2)
	var shift := rng.randi_range(0, count - 1)
	for i in count:
		var kind := "rizek"
		var roll := rng.randf()
		if _waves > 2 and i == 0 and roll < 0.4:
			kind = "budik"
		elif i > 0 and roll < 0.07:
			kind = "buchta"
		elif roll > 0.75:
			kind = "klobasa"
		elif roll > 0.5:
			kind = "cibule"
		# Každý kus má svůj pruh, ať se budík neschová za řízkem.
		var lane := 0.76 / count
		_add(kind, 0.12 + lane * ((i + shift) % count + rng.randf()))


func _add(kind: String, x := 0.5) -> void:
	_next_id += 1
	var vy := rng.randf_range(1.51, 1.86)
	var to := clampf(x + rng.randf_range(-0.2, 0.2), 0.12, 0.88)
	var piece := {id = _next_id, kind = kind, x = x, vx = (to - x) / (2.0 * vy / GRAVITY), vy = vy, age = 0.01}
	for p in 2:
		_flying[p].append(piece.duplicate())
