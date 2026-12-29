extends Minigame
## Babka v okně: oba se plíží ke vchodu. Když babka kouká, musí každý stát.
##
## Vstup: {hold = true, t}, dokud se drží, opakuje se {hold = true, beat = true, t}, puštění {hold = false, t}.
## Údaj t je čas hry na telefonu (PhoneClock), díky němu nerozhoduje, čí Wi-Fi je rychlejší. Klid po
## postavení obrazovky chodí bez t. Chycený je jen ten, o kom PC ví, že držel i po začátku pohledu.
##
## Pohled PC: phase "priprava" | "klid" | "varovani" | "kouka" | "konec", ready_in, left, time, pos (0 až 100),
## moving, caught (zbytek v s), catches. Telefon místo pohledu babky dostane jen fázi "hra", kouká se na PC.

const READY := 3.0
const SECONDS := 45.0
const SHOW_SECONDS := 4.0
const STEP := 1.0 / 60.0
const DOOR := 100.0
const SLOW := 3.4
const FAST := 8.6
const SPEED_UP := 2.0
const WARN_MIN := 0.28
const WARN_MAX := 0.95
## Po otočení ještě chvilku nic neplatí, stejně jako těsně před koncem pohledu.
const GRACE := 0.18
const BACK := 22.0
const CAUGHT := 1.3
## Jak často je varování planý poplach.
const FAKE := 0.25
## O kolik nejvýš se zprávě věří, že vznikla dřív, než dorazila.
const LATE := 0.2
## Jak dlouho se jede, když telefon mlčí. Drží-li hráč, ozve se desetkrát za sekundu.
const SILENCE := 0.4

var _phase := "klid"
var _next := 0.0
var _looking := 0.0
var _time := -READY
var _rest := 0.0
var _pos: Array[float] = [0.0, 0.0]
## Jak dlouho se drží, záporné znamená, že hráč stojí. Místo je vždycky _from a cesta za tuhle dobu.
var _held: Array[float] = [-1.0, -1.0]
var _from: Array[float] = [0.0, 0.0]
## Doba držení při poslední zprávě. Bez další zprávy se hráč vrátí sem.
var _sure: Array[float] = [0.0, 0.0]
var _silent: Array[float] = [0.0, 0.0]
## Kdy se babka naposled otočila zpátky.
var _clear := 0.0
var _lost: Array[bool] = [false, false]
var _caught: Array[float] = [0.0, 0.0]
var _catches: Array[int] = [0, 0]
var _over := -1.0


func info() -> Dictionary:
	return {id = "babka_okno", title = "Babka v okně", kind = "duel", controls = ["podrzeni"],
			rules = "Drž a plížíš se. Když se babka otočí, pusť. První u vchodu vyhrává."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_next = rng.randf_range(2.2, 4.0)


func handle_input(player: int, data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not hold is bool or _over >= 0.0:
		return
	var beat: Variant = data.get("beat")
	if not hold:
		_let_go(player, data)
	elif beat is bool and beat:
		_still_holds(player, data)
	elif _held[player] < 0.0 and _caught[player] <= 0.0:
		var at := _happened(data)
		_start(player, _until() - maxf(at, _clear))
		if _seen(at) and _next > GRACE:
			_catch(player)


## Zpráva o stisku letěla sítí, takže hráč už kousek ušel.
func _start(p: int, already: float) -> void:
	_from[p] = _pos[p]
	_silent[p] = 0.0
	_lost[p] = false
	_go(p, maxf(0.0, already))
	_sure[p] = _held[p]


func _still_holds(p: int, data: Dictionary) -> void:
	if _held[p] >= 0.0:
		_silent[p] = 0.0
		_sure[p] = _held[p]
		if _seen(_happened(data)):
			_catch(p)
	elif _lost[p] and _phase != "kouka":
		_start(p, 0.0)


func _let_go(p: int, data: Dictionary) -> void:
	_lost[p] = false
	if _held[p] < 0.0:
		return
	var at := _happened(data)
	if not data.has("t"):
		_go(p, _sure[p])
	elif _seen(at):
		_catch(p)
	else:
		_go(p, clampf(_held[p] - (_until() - at), 0.0, _held[p]))
	_held[p] = -1.0


## Kdy se na telefonu stalo to, o čem zpráva mluví. Telefon zná čas hry z pohledů, tedy o cestu tam
## pozdě, a zpráva letí zpátky. Pravda je uprostřed.
func _happened(data: Dictionary) -> float:
	return clampf((_time + number(data, "t", _time)) / 2.0, _time - LATE, _time)


## Do kdy se šlo. Pod dohledem figurka stojí, i když hráč drží.
func _until() -> float:
	return _time - _looking if _phase == "kouka" else _time


## Viděla by babka pohyb v tomhle čase?
func _seen(at: float) -> bool:
	return _phase == "kouka" and at > _time - _looking + GRACE


func _catch(p: int) -> void:
	_caught[p] = CAUGHT
	_catches[p] += 1
	_held[p] = -1.0
	_lost[p] = false
	_pos[p] = maxf(0.0, _pos[p] - BACK)


## Postaví hráče tam, kam dojde za danou dobu držení.
func _go(p: int, held: float) -> void:
	_held[p] = held
	var ramp := minf(held, SPEED_UP)
	var way := SLOW * held + (FAST - SLOW) * (ramp * ramp / (2.0 * SPEED_UP) + held - ramp)
	_pos[p] = minf(DOOR, _from[p] + way * (1.0 + handicap[p]))


func tick(delta: float) -> void:
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_advance()


func _advance() -> void:
	if _over >= 0.0:
		_over += STEP
		return
	_time += STEP
	if _time >= 0.0:
		_turn()
	for p in 2:
		_sneak(p)
	if _time >= SECONDS or _pos.max() >= DOOR:
		_over = 0.0
		_held.assign([-1.0, -1.0])


func _turn() -> void:
	_next -= STEP
	_looking += STEP
	if _next > 0.0:
		return
	if _phase == "klid":
		_phase = "varovani"
		_next = rng.randf_range(WARN_MIN, WARN_MAX)
	elif _phase == "varovani" and rng.randf() >= FAKE:
		_phase = "kouka"
		_looking = 0.0
		_next = rng.randf_range(1.0, 2.2)
	else:
		if _phase == "kouka":
			_clear = _time
		_phase = "klid"
		_next = rng.randf_range(1.4, 4.0)


func _sneak(p: int) -> void:
	_caught[p] = maxf(0.0, _caught[p] - STEP)
	if _held[p] < 0.0:
		return
	_silent[p] += STEP
	if _silent[p] > SILENCE:
		_go(p, _sure[p])
		_held[p] = -1.0
		_lost[p] = true
	elif _phase != "kouka" and _time >= 0.0:
		_go(p, _held[p] + STEP)


func view_for(who: int) -> Dictionary:
	var phase := "konec" if _over >= 0.0 else ("priprava" if _time < 0.0 else _phase)
	var v := {phase = phase, ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS), total = SECONDS,
			time = _time, pos = _pos.duplicate(), caught = _caught.duplicate(), catches = _catches.duplicate(),
			winner = _winner() if _over >= 0.0 else -1}
	if who == PC:
		v.moving = [_held[0] >= 0.0 and _time >= 0.0, _held[1] >= 0.0 and _time >= 0.0]
	elif phase not in ["priprava", "konec"]:
		v.phase = "hra"
	return v


func _winner() -> int:
	return -1 if _pos[0] == _pos[1] else (0 if _pos[0] > _pos[1] else 1)


func result() -> Dictionary:
	return {winner = _winner()} if _over >= SHOW_SECONDS else {}
