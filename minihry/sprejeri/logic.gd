extends Minigame
## Sprejeři: každý vystříká svoji půlku šablony na zdi garáží. Rychlý tah kryje málo, vedle se počítá
## a když hlídač svítí, nikdo nestříká. Koho přistihne, ten oba připraví o čas.
##
## Vstup: {x, y} prst na své půlce 0 až 1, start = prst právě dopadl, {off = true} puštěno.
## Pohled: phase, ready_in, left, total, kind, done [podíl hotového], over (podíl vedle), caught [kolikrát],
## a paint: telefon jen svoji půlku, PC [levá, pravá]. PC navíc cans [{at, live}], patrol a t.
## Telefon o hlídači neví, výstraha je jen na PC.

const READY := 3.0
const SECONDS := 42.0
const SHOW := 3.4
const NEED := 0.75
const MOST_OVER := 0.25
## Dosah spreje v políčkách, kolik barvy přidá za sekundu a jak rychle ruka stíhá prst.
const REACH := 1.75
const FLOW := 5.5
const HAND := 45.0
## Bez zprávy z telefonu sprej po chvíli utichne.
const SILENCE := 0.6
const PENALTY := 4.0
const WARN := 1.3
const LIGHT := 1.7
## Kolik světla se odpustí, než hlídač zařve.
const GRACE := 0.35

var _phase := "pripravit"
var _left := READY
var _kind := ""
var _cells: Array[PackedByteArray] = []
var _needed: Array[int] = [0, 0]
var _paint: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _at: Array[Vector2] = [Vector2.ONE * 10, Vector2.ONE * 10]
var _aim: Array[Vector2] = [Vector2.ONE * 10, Vector2.ONE * 10]
var _live: Array[bool] = [false, false]
var _quiet: Array[float] = [0.0, 0.0]
var _done: Array[float] = [0.0, 0.0]
var _over := 0.0
var _patrol := "klid"
var _timer := 0.0
var _total := 1.0
var _lit: Array[float] = [0.0, 0.0]
var _caught: Array[int] = [0, 0]


func info() -> Dictionary:
	return {id = "sprejeri", title = "Sprejeři", kind = "coop", maps = ["sidliste"], controls = ["tah"],
			rules = "Každý vystříkejte svoji půlku obrázku, pomalu a ne vedle. Když hlídač svítí, prst pryč!"}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_kind = SprayStencil.KINDS[rng.randi() % SprayStencil.KINDS.size()]
	for p in 2:
		_cells.append(SprayStencil.cells(_kind, p))
		_needed[p] = _cells[p].count(1)
		_paint[p].resize(SprayStencil.W * SprayStencil.H)
	_enter("klid", rng.randf_range(5.0, 8.0))


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("off"):
		_live[player] = false
		return
	var x := number(data, "x", -1.0)
	var y := number(data, "y", -1.0)
	if _phase != "hra" or x < 0.0 or y < 0.0:
		return
	_aim[player] = Vector2(minf(x, 1.0) * SprayStencil.W, minf(y, 1.0) * SprayStencil.H)
	if not _live[player]:
		_at[player] = _aim[player]
	_live[player] = true
	_quiet[player] = 0.0


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	if _phase == "konec":
		return
	_left -= delta
	if _phase == "hra":
		_watch(delta)
		for p in 2:
			_quiet[p] += delta
			if _quiet[p] > SILENCE:
				_live[p] = false
			if _live[p]:
				_spray(p, delta)
		_count()
		if _done.min() >= NEED or _over > MOST_OVER:
			_left = 0.0
	if _left > 0.0:
		return
	match _phase:
		"pripravit":
			_phase = "hra"
			_left = SECONDS
		"hra":
			_phase = "ukaz"
			_left = SHOW
			_live = [false, false]
			_patrol = "klid"
		_:
			_phase = "konec"


func _spray(p: int, delta: float) -> void:
	var from := _at[p]
	_at[p] = from.move_toward(_aim[p], HAND * delta)
	var steps := maxi(1, ceili(from.distance_to(_at[p])))
	for i in steps:
		_puff(p, from.lerp(_at[p], (i + 1.0) / steps), FLOW * delta / steps)


func _puff(p: int, at: Vector2, amount: float) -> void:
	for y in range(maxi(0, floori(at.y - REACH)), mini(SprayStencil.H, ceili(at.y + REACH))):
		for x in range(maxi(0, floori(at.x - REACH)), mini(SprayStencil.W, ceili(at.x + REACH))):
			var far := at.distance_to(Vector2(x + 0.5, y + 0.5))
			if far < REACH:
				var i := y * SprayStencil.W + x
				_paint[p][i] = minf(1.0, _paint[p][i] + amount * (1.25 - far / REACH * 0.75))


func _count() -> void:
	var beside := 0
	for p in 2:
		var good := 0
		for i in _cells[p].size():
			if _paint[p][i] >= 0.5:
				good += int(_cells[p][i] == 1)
				beside += int(_cells[p][i] == 0)
		_done[p] = good / float(_needed[p])
	_over = beside / float(_needed[0] + _needed[1])


func _watch(delta: float) -> void:
	_timer -= delta
	if _patrol == "sviti":
		for p in 2:
			var before := _lit[p]
			_lit[p] += delta if _live[p] else 0.0
			if before < GRACE and _lit[p] >= GRACE:
				_caught[p] += 1
				_left -= PENALTY
	if _timer > 0.0:
		return
	match _patrol:
		"klid":
			_enter("varuje", WARN)
		"varuje":
			_lit = [0.0, 0.0]
			_enter("sviti", LIGHT)
		_:
			_enter("klid", rng.randf_range(4.0, 8.5))


func _enter(patrol: String, seconds: float) -> void:
	_patrol = patrol
	_timer = seconds
	_total = seconds


## Barva po čtvrtinách, víc by nikdo nepoznal.
func _seen_paint(p: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_paint[p].size())
	for i in out.size():
		out[i] = floori(_paint[p][i] * 4.0)
	return out


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, ready_in = maxf(0.0, _left) if _phase == "pripravit" else 0.0, left = maxf(0.0, _left) if _phase == "hra" else 0.0,
			total = SECONDS, kind = _kind, done = _done.duplicate(), over = _over, caught = _caught.duplicate()}
	if who == PC:
		v.paint = [_seen_paint(0), _seen_paint(1)]
		v.cans = [{at = _at[0], live = _live[0]}, {at = _at[1], live = _live[1]}]
		v.patrol = _patrol
		v.t = clampf(1.0 - _timer / _total, 0.0, 1.0)
	else:
		v.paint = _seen_paint(who)
	return v


func result() -> Dictionary:
	return {success = _done.min() >= NEED and _over <= MOST_OVER} if _phase == "konec" else {}
