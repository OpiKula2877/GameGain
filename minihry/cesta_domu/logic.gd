extends Minigame
## Cesta domů: oba tajně nakreslí trasu z hospody ke vchodu, v každé půlce dvora přes jednu ze dvou
## zastávek. Počítá se, jak velkou část cesty mají společnou, a v průměru za tři večery jí musí být dost.
## Kdo nedojde, má večer za nulu.
##
## Proti dohodě předem: dvůr je souměrný a každému telefonu se zvlášť losuje, jestli ho ukáže zrcadlově.
## „Oba zleva“, „ty zleva, já zprava“ i „tou nejkratší“ proto vyjde nejvýš tak často jako hod mincí.
## Rozhodují jen obrázky a ty se neopakují. PC dvůr před odhalením nezná.

const ROUNDS := 3
const SECONDS := 14.0
const SHOW_SECONDS := 6.0
## Za jak dlouho po odhalení obě figurky dojdou. Do té doby telefon výsledek neprozradí.
const ARRIVE := 3.6
## Jak blízko musí trasy vést, aby byl kus společný, a jak velká část cesty musí být společná v průměru.
const NEAR := 0.8
const SHARE := 0.55
## Nejvíc bodů v jedné zprávě a nejvíc zpráv za sekundu. Poctivý telefon posílá nejvýš 20.
const MOST_POINTS := 32
const MOST_MESSAGES := 30.0

## Obrázky, soubory ui/obrazky/vec_<id>.webp.
const PLACES: Array[String] = ["lavicka", "houpacka", "piskoviste", "klepadlo", "kontejner", "stanek", "vecerka", "trafacka",
		"zastavka", "prolezacka", "budka", "automat", "michacka", "chata", "hodiny", "pomnik"]
const BLOCKS: Array[String] = ["vykop", "hromada", "bagr", "kaluz"]

var _phase := "kresli"
var _index := 0
## Společná část cesty v každém odehraném večeru, 0 až 1.
var _shares: Array[float] = []
var _left := SECONDS
## Dvůr tohohle kola: {stops, blocks} s místy a k nim obrázky.
var _yard := {}
var _stop_ids: Array = []
var _block_ids: Array = []
var _used: Array = []
var _routes: Array[CestaRoute] = []
## Kdo má dvůr zrcadlově.
var _mirrored: Array[bool] = [false, false]
var _budget: Array[float] = [0.0, 0.0]
## Společné úseky obou tras v tomhle kole.
var _common: Array = []


func info() -> Dictionary:
	return {id = "cesta_domu", title = "Cesta domů", kind = "coop", controls = ["tah"],
			rules = "Oba tajně nakreslete cestu z hospody domů přes jednu zelenou a jednu fialovou zastávku. Za tři večery musíte mít společných aspoň %d %% cesty." % roundi(SHARE * 100)}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_new_round()


func _new_round() -> void:
	_phase = "kresli"
	_left = SECONDS
	_yard = CestaYard.make(rng)
	_stop_ids = shuffled(PLACES.filter(func(id: String) -> bool: return not _used.has(id)), rng).slice(0, _yard.stops.size())
	_used += _stop_ids
	_block_ids = shuffled(BLOCKS, rng).slice(0, _yard.blocks.size())
	_mirrored = [rng.randi() % 2 == 1, rng.randi() % 2 == 1]
	_routes.assign([CestaRoute.new(_yard.stops, _yard.blocks), CestaRoute.new(_yard.stops, _yard.blocks)])
	_budget = [MOST_MESSAGES / 4.0, MOST_MESSAGES / 4.0]


## {draw = body prstu na mapě v rozsahu 0 až 1, start = prst právě dopadl}
func handle_input(player: int, data: Dictionary) -> void:
	var draw: Variant = data.get("draw")
	if _phase != "kresli" or not draw is PackedVector2Array or draw.is_empty() or draw.size() > MOST_POINTS or _budget[player] < 1.0:
		return
	_budget[player] -= 1.0
	var fingers := PackedVector2Array()
	for p: Vector2 in draw:
		if not p.is_finite():
			return
		fingers.append(_seen_by(player, (p.clamp(Vector2.ZERO, Vector2.ONE) - Vector2.ONE / 2.0) * CestaYard.HALF * 2.0))
	var start: Variant = data.get("start")
	_routes[player].stroke(fingers, start is bool and start)
	if _routes[0].home and _routes[1].home:
		_reveal()


## Převod mezi dvorem a mapou hráče. Zrcadlo je samo sobě opakem.
func _seen_by(player: int, at: Vector2) -> Vector2:
	return Vector2(-at.x, at.y) if player != PC and _mirrored[player] else at


func tick(delta: float) -> void:
	for p in 2:
		_budget[p] = minf(_budget[p] + delta * MOST_MESSAGES, MOST_MESSAGES / 4.0)
	if _phase == "konec":
		return
	_left -= delta
	if _left > 0.0:
		return
	if _phase == "kresli":
		for r in _routes:
			r.finish()
		_reveal()
	elif _is_decided():
		_phase = "konec"
	else:
		_index += 1
		_new_round()


func _sum() -> float:
	return _shares.reduce(func(sum: float, s: float) -> float: return sum + s, 0.0)


## Nemá smysl hrát dál, když už je hotovo, nebo by nestačil ani dokonalý zbytek.
func _is_decided() -> bool:
	return _shares.size() == ROUNDS or _sum() >= SHARE * ROUNDS or _sum() + ROUNDS - _shares.size() < SHARE * ROUNDS


func _reveal() -> void:
	var a := _routes[0].points
	var b := _routes[1].points
	_common = [CestaRoute.common(a, b, NEAR), CestaRoute.common(b, a, NEAR)]
	var share := minf(CestaRoute.part(a, _common[0]), CestaRoute.part(b, _common[1]))
	_shares.append(share if _routes[0].home and _routes[1].home else 0.0)
	_phase = "odhaleni"
	_left = SHOW_SECONDS


## Cizí trasa je v pohledu až po odhalení. PC do té doby neví ani to, kde co na dvoře stojí.
func view_for(who: int) -> Dictionary:
	var open := _phase != "kresli"
	var v := {phase = _phase, index = _index, rounds = ROUNDS, shares = _shares.duplicate(), done = _sum() / ROUNDS, need = SHARE, left = maxf(0.0, _left),
			total = SHOW_SECONDS if open else SECONDS, answered = [_routes[0].home, _routes[1].home]}
	if open:
		v.common = _common.duplicate(true)
	if who == PC and not open:
		return v
	v.stops = _pictures(who, _stop_ids, _yard.stops)
	v.blocks = _pictures(who, _block_ids, _yard.blocks)
	if open:
		v.routes = [_line(who, 0), _line(who, 1)]
	else:
		v.route = _line(who, who)
	return v


func _pictures(who: int, ids: Array, places: PackedVector2Array) -> Array:
	var out := []
	for i in places.size():
		out.append({id = ids[i], at = _seen_by(who, places[i])})
	return out


func _line(who: int, player: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in _routes[player].points:
		out.append(_seen_by(who, p))
	return out


func result() -> Dictionary:
	return {success = _sum() >= SHARE * ROUNDS} if _phase == "konec" else {}
