extends Minigame
## Motání: nasypat náklonem, zavinout obkreslením křivky, zalepit jedním rovným tahem. Pak hodnotí porota.
##
## Každý jede svým tempem. Sypání počítá PC, oba tahy měří telefon a posílá jejich stav.
## Vstup: {tilt = −1 až 1}, {roll = [kam až, průměrná odchylka, ms]} průběžně,
## {seal = [pokrytí, průměrná odchylka, ms]} jednou. Odchylky jsou v šířkách plochy.
## Pohled: phase ("priprava" | "prace" | "porota"), ready_in, curve, step (0 sype, 1 motá, 2 lepí, 3 hotovo),
## rest (pauza před krokem), limit (zbývá na krok), bag, fill, roll, seal, shown (kolik porotců ukázalo),
## points (jen ukázané známky), over. Co je na stole, vidí všichni, známky až od poroty.

const READY := 2.5
const BREATH := 0.8
const COLUMNS := 10
const POUR_SECONDS := 7.5
const BAG_SPEED := 1.4
## Na kolik sloupců se hromádka při sypání rozprskne.
const SPREAD := 1.4
const LIMITS := [POUR_SECONDS, 15.0, 9.0]
const CURVES := ["snek", "vlna", "klicka"]
const CURVE_POINTS := 90
## Od kdy se tah počítá za dotažený.
const ROLL_DONE := 0.985
const SEAL_DONE := 0.3
const ACCURACY := 70.0
const SPEED := 30.0
const JURY_STEP := 1.6
const JURY_PAUSE := 1.2
const SHOW_SECONDS := 3.4

var _time := -READY
var _curve := ""
var _step: Array[int] = [0, 0]
var _rest: Array[float] = [0.0, 0.0]
var _spent: Array[float] = [0.0, 0.0]
var _tilt: Array[float] = [0.0, 0.0]
var _bag: Array[float] = [0.5, 0.5]
var _fill: Array[Array] = [[], []]
var _roll: Array[Array] = [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
var _seal: Array[Array] = [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
var _jury := -1.0


func info() -> Dictionary:
	return {id = "motani", title = "Motání", kind = "duel", controls = ["naklon", "tah"],
			rules = "Nasyp náklonem, zaviň obkreslením čáry, zalep jedním rovným tahem. Porota cení přesnost i rychlost."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_curve = CURVES[rng.randi() % CURVES.size()]
	for p in 2:
		_fill[p].resize(COLUMNS)
		_fill[p].fill(0.0)


## Kolik má být ve sloupci, tenký konec je vlevo. Průměr je 1.
static func target(column: int) -> float:
	return lerpf(0.5, 1.5, column / float(COLUMNS - 1))


## Křivka na obkreslení ve čtverci 0 až 1.
static func curve(kind: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in CURVE_POINTS + 1:
		var t := i / float(CURVE_POINTS)
		match kind:
			"snek":
				out.append(Vector2(0.5, 0.5) + Vector2.from_angle(PI * 0.75 + t * TAU * 1.75) * lerpf(0.42, 0.07, t))
			"vlna":
				out.append(Vector2(0.09 + 0.82 * t, 0.5 + 0.34 * sin(t * TAU * 1.5)))
			_:
				# Smyčka: dolů, kolečko a zase nahoru.
				out.append(Vector2(0.09 + 0.82 * t + 0.24 * sin(t * TAU), 0.55 - 0.36 * cos(t * TAU) * (1.0 if t > 0.25 and t < 0.75 else 0.8)))
	return out


# --- Známky ---

static func fill_points(fill: Array) -> int:
	var error := 0.0
	for i in COLUMNS:
		error += absf(fill[i] - target(i)) / COLUMNS
	return roundi((ACCURACY + SPEED) * clampf(1.0 - (error - 0.07) / 0.75, 0.0, 1.0))


static func roll_points(roll: Array, help := 0.0) -> int:
	return _stroke_points(roll, ROLL_DONE, 0.012, 0.075, 2.8, 10.0, help)


static func seal_points(seal: Array, help := 0.0) -> int:
	return _stroke_points(seal, 0.9, 0.006, 0.06, 0.45, 2.2, help)


static func _stroke_points(stroke: Array, done: float, clean: float, sloppy: float, fast: float, slow: float, help: float) -> int:
	var exact := clampf(1.0 - (stroke[1] - clean) / (sloppy - clean), 0.0, 1.0)
	var swift := clampf(1.0 - (stroke[2] / 1000.0 * (1.0 - help) - fast) / (slow - fast), 0.0, 1.0) if stroke[0] >= done else 0.0
	return roundi(ACCURACY * exact * clampf(stroke[0], 0.0, 1.0) + SPEED * swift * exact)


func _points(p: int) -> Array[int]:
	return [fill_points(_fill[p]), roll_points(_roll[p], handicap[p]), seal_points(_seal[p], handicap[p])]


# --- Vstupy ---

func handle_input(player: int, data: Dictionary) -> void:
	if _jury >= 0.0:
		return
	if data.has("tilt"):
		_tilt[player] = clampf(number(data, "tilt", _tilt[player]), -1.0, 1.0)
	if _time < 0.0 or _rest[player] > 0.0:
		return
	if _step[player] == 1 and _is_stroke(data.get("roll")):
		var at := clampf(data.roll[0], 0.0, 1.0)
		if at >= _roll[player][0]:
			_roll[player] = [at, clampf(data.roll[1], 0.0, 1.0), clampf(data.roll[2], 0.0, 60000.0)]
		if at >= ROLL_DONE:
			_next(player)
	elif _step[player] == 2 and _is_stroke(data.get("seal")) and data.seal[0] >= SEAL_DONE:
		_seal[player] = [clampf(data.seal[0], 0.0, 1.0), clampf(data.seal[1], 0.0, 1.0), clampf(data.seal[2], 0.0, 60000.0)]
		_next(player)


static func _is_stroke(value: Variant) -> bool:
	return value is Array and value.size() == 3 and value.all(
			func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n))


func _next(p: int) -> void:
	_step[p] += 1
	_rest[p] = BREATH
	_spent[p] = 0.0


# --- Čas ---

func tick(delta: float) -> void:
	# Po zadrhnutí by se jinak všechno vysypalo na jedno místo.
	while delta > 0.0:
		var bit := minf(delta, 0.05)
		delta -= bit
		_tick(bit)


func _tick(delta: float) -> void:
	if _jury >= 0.0:
		_jury += delta
		return
	_time += delta
	for p in 2:
		if _step[p] == 0:
			_bag[p] = move_toward(_bag[p], 0.5 + 0.5 * _tilt[p], BAG_SPEED * delta)
	if _time < 0.0:
		return
	for p in 2:
		if _rest[p] > 0.0:
			_rest[p] -= delta
			continue
		if _step[p] > 2:
			continue
		if _step[p] == 0:
			_pour(p, minf(delta, POUR_SECONDS - _spent[p]))
		_spent[p] += delta
		if _spent[p] >= LIMITS[_step[p]]:
			_next(p)
	if _step.min() > 2 and _rest.max() <= 0.0:
		_jury = 0.0


func _pour(p: int, delta: float) -> void:
	var at := _bag[p] * COLUMNS - 0.5
	var weights: Array[float] = []
	var sum := 0.0
	for i in COLUMNS:
		weights.append(maxf(0.0, 1.0 - absf(i - at) / SPREAD))
		sum += weights[i]
	for i in COLUMNS:
		_fill[p][i] += COLUMNS * delta / POUR_SECONDS * weights[i] / sum


func _shown() -> int:
	if _jury < 0.0:
		return 0
	return mini(3, floori(_jury / JURY_STEP))


func _is_over() -> bool:
	return _jury >= 3.0 * JURY_STEP + JURY_PAUSE


func view_for(_who: int) -> Dictionary:
	var shown := _shown()
	var limit := [0.0, 0.0]
	for p in 2:
		if _step[p] < 3:
			limit[p] = maxf(0.0, LIMITS[_step[p]] - _spent[p])
	return {phase = "porota" if _jury >= 0.0 else ("prace" if _time >= 0.0 else "priprava"), ready_in = maxf(0.0, -_time),
			curve = _curve, step = _step.duplicate(), rest = [maxf(0.0, _rest[0]), maxf(0.0, _rest[1])], limit = limit,
			bag = _bag.duplicate(), fill = _fill.duplicate(true), roll = _roll.duplicate(true), seal = _seal.duplicate(true),
			shown = shown, points = [_points(0).slice(0, shown), _points(1).slice(0, shown)], over = _is_over()}


func result() -> Dictionary:
	if _jury < 3.0 * JURY_STEP + JURY_PAUSE + SHOW_SECONDS:
		return {}
	var a: int = _points(0).reduce(func(x: int, y: int) -> int: return x + y)
	var b: int = _points(1).reduce(func(x: int, y: int) -> int: return x + y)
	return {winner = -1 if a == b else (0 if a > b else 1)}
