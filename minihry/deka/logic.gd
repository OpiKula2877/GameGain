extends Minigame
## Záchranná deka: z oken padají věci a dvojice je chytá do deky. Každý drží jeden konec,
## deka chytá jen napnutá. Stačí zachránit 8 z 12 věcí.

const TOTAL := 12
const NEED := 8
const READY := 3.0
const SHOW := 3.0

## Dvůr je široký od −EDGE do EDGE, věci padají o kus blíž ke středu.
const EDGE := 6.0
const WINDOWS: Array[float] = [-4.5, -2.7, -0.9, 0.9, 2.7, 4.5]
const FLOORS := 3

const RUN := 6.4
## Deka: blíž k sobě hráči nedojdou, dál od sebe je nepustí. Napnutá chytá až od TAUT.
const CLOSEST := 1.0
const LONGEST := 4.0
const TAUT := 2.35
## Délka volné látky. Ruce jsou o ARM blíž u sebe než figurky.
const CLOTH := 1.6
const ARM := 0.42
## O kolik dál od ruky musí věc spadnout, aby nesjela přes okraj.
const RIM := 0.4

## Okno se rozsvítí, pak věc padá. Mezery mezi dopady se zkracují.
const WARNING := 0.9
const FALL := 1.5
const FIRST_GAP := 2.7
const LAST_GAP := 1.8
## Kolik času z mezery zbyde na rozmyšlenou.
const THINKING := 0.42
## Jak dlouho zůstane dopadlá věc v pohledu, než se přesune mezi zachráněné nebo do střepů.
const LINGER := 0.9

const KINDS: Array[String] = ["deka_televize", "deka_klavir", "deka_kvetinac", "pracka", "trpaslik", "kachna", "zachod_misa", "gauc"]

var _time := 0.0
var _players: Array[float] = [-1.4, 1.4]
var _aims: Array[float] = [-1.4, 1.4]
## [{id, kind, x, level, lands}] podle času dopadu.
var _plan: Array[Dictionary] = []
## Věci po dopadu: id -> "chyceno" nebo "rozbito".
var _landed := {}
var _saved: Array[String] = []
## [[druh, x]]
var _wrecks: Array = []
var _over_at := INF


func info() -> Dictionary:
	return {id = "deka", title = "Záchranná deka", kind = "coop", controls = ["posuvnik"],
			rules = "Sousedi vyhazují z oken cennosti. Chytejte je do deky, chytá jen napnutá. Stačí 8 z 12."}


## Místo na dvoře na hodnotu posuvníku a zpátky.
static func to_slider(x: float) -> float:
	return (x + EDGE) / (EDGE * 2.0)


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var kinds := shuffled(KINDS, rng) + shuffled(KINDS, rng)
	var lands := READY + WARNING + FALL
	var x := 0.0
	for i in TOTAL:
		var gap := lerpf(FIRST_GAP, LAST_GAP, i / (TOTAL - 1.0))
		if i > 0:
			lands += gap
		x = _next_window(x, (gap - THINKING) * RUN)
		_plan.append({id = i, kind = kinds[i], x = x, level = rng.randi_range(0, FLOORS - 1), lands = lands})


## Jiné okno než minule, ale ne dál, než se dá doběhnout.
func _next_window(last: float, reach: float) -> float:
	var near := WINDOWS.filter(func(w: float) -> bool: return absf(w - last) > 0.1 and absf(w - last) <= reach)
	return near[rng.randi() % near.size()]


func handle_input(player: int, data: Dictionary) -> void:
	var v := number(data, "x", -1.0)
	if v >= 0.0:
		_aims[player] = lerpf(-EDGE, EDGE, minf(v, 1.0))


## Průvěs látky mezi hráči vzdálenými gap. Napnutá se prověsí jen kousek.
static func sag(gap: float) -> float:
	var hands := gap - ARM * 2.0
	return minf(0.05 + sqrt(maxf(0.0, 0.375 * CLOTH * (CLOTH - hands))), 1.0)


func _taut() -> bool:
	return _players[1] - _players[0] >= TAUT


func tick(delta: float) -> void:
	_time += delta
	_run(delta)
	for t: Dictionary in _plan:
		if _time >= t.lands and not _landed.has(t.id) and _over_at == INF:
			_land(t)


func _run(delta: float) -> void:
	for p in 2:
		_players[p] = move_toward(_players[p], _aims[p], RUN * delta)
	var gap := _players[1] - _players[0]
	var fix := (clampf(gap, CLOSEST, LONGEST) - gap) / 2.0
	# Když se přetahují nebo do sebe vrazí, ustoupí každý o půlku.
	_players[0] = clampf(_players[0] - fix, -EDGE, EDGE - CLOSEST)
	_players[1] = clampf(_players[1] + fix, _players[0] + CLOSEST, _players[0] + LONGEST)


func _land(t: Dictionary) -> void:
	var caught: bool = _taut() and t.x > _players[0] + RIM and t.x < _players[1] - RIM
	_landed[t.id] = "chyceno" if caught else "rozbito"
	if caught:
		_saved.append(t.kind)
	else:
		_wrecks.append([t.kind, t.x])
	if _saved.size() >= NEED or _wrecks.size() > TOTAL - NEED:
		_over_at = _time


func _things() -> Array:
	var out := []
	for t: Dictionary in _plan:
		var until: float = t.lands - _time
		if _landed.has(t.id):
			if until > -LINGER:
				out.append({id = t.id, kind = t.kind, x = t.x, level = t.level, state = _landed[t.id], fall = 1.0})
		elif until < WARNING + FALL and _over_at == INF:
			out.append({id = t.id, kind = t.kind, x = t.x, level = t.level, state = "okno" if until > FALL else "pada",
					fall = clampf(1.0 - until / FALL, 0.0, 1.0)})
	return out


func view_for(who: int) -> Dictionary:
	var v := {phase = "pripravit" if _time < READY else ("hra" if _over_at == INF else "konec"), ready_in = maxf(0.0, READY - _time),
			players = _players.duplicate(), taut = _taut(), saved = _saved.duplicate(), lost = _wrecks.size(), need = NEED, total = TOTAL}
	if who == PC:
		v.merge({things = _things(), wrecks = _wrecks.duplicate(true)})
	else:
		v.aim = to_slider(_aims[who])
	return v


func result() -> Dictionary:
	return {success = _saved.size() >= NEED} if _time >= _over_at + SHOW else {}
