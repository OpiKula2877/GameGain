extends Minigame
## Stejný taneček: 10 dob, v každé oba tajně švihnou jedním směrem. Shoda je společný krok.
##
## Zakázaný směr je v každé době jiný a platí pro oba, vlastní poslední krok se nesmí opakovat.
## Kdo sleduje, co minule udělal druhý, ví, co mu zbývá. Občas má navíc někdo křeč, tedy další
## zákaz, o kterém druhý neví. Díky ní nestačí dohoda „vždycky první dovolený směr“.
## Společný krok vždycky existuje.
##
## Jestli se krok stihl, měří telefon od chvíle, kdy mu doba začala. Zpráva smí po síti
## dorazit až o GRACE později.
##
## Vstup: {move = "nahoru" | "dolu" | "vlevo" | "vpravo", beat = číslo doby, ms = kdy v ní}, konečné.
## Pohled: phase "priprava" | "doba" | "ukazka" | "konec", left, since (vteřin od začátku doby),
## beat (0 až 9), matches, history (true = shoda za každou odehranou dobu), answered, ban, last
## (minulé kroky, "" = nic), v ukázce moves a cramps. Na telefonu allowed, cramp a mine.

const MOVES: Array[String] = ["nahoru", "dolu", "vlevo", "vpravo"]
const BEATS := 10
const NEED := 6
const READY := 3.0
## Celá doba i s ukázkou je šest úderů hudby: čtyři na rozmyšlenou, na pátý se tančí.
const PULSE := 0.65
const BEAT := 2.3
const GRACE := 0.3
const SHOW := 1.3
const END := 3.4
## Jak často má hráč křeč.
const CRAMP := 0.5

var _phase := "priprava"
var _left := READY
var _beat := 0
var _history: Array[bool] = []
var _moves: Array[String] = ["", ""]
var _last: Array[String] = ["", ""]
var _cramps: Array[String] = ["", ""]
var _banned := ""


func info() -> Dictionary:
	return {id = "tanecek", title = "Stejný taneček", kind = "coop", controls = ["svih"],
			rules = "V každé době švihněte oba stejným směrem. Nemluvit! Stačí 6 shod z 10."}


func handle_input(player: int, data: Dictionary) -> void:
	var move: Variant = data.get("move")
	var beat: Variant = data.get("beat")
	if _phase != "doba" or _moves[player] != "" or not beat is int or beat != _beat:
		return
	if move is String and _allowed(player).has(move) and number(data, "ms", INF) <= BEAT * 1000.0:
		_moves[player] = move


## Doba trvá vždycky stejně dlouho, aby se tančilo do rytmu.
func tick(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		"priprava":
			_begin()
		"doba":
			_phase = "ukazka"
			_left = SHOW
			_history.append(_moves[0] != "" and _moves[0] == _moves[1])
		"ukazka":
			var missed := _history.count(false)
			if _matches() >= NEED or missed > BEATS - NEED:
				_phase = "konec"
				_left = END
				return
			_beat += 1
			_last = _moves.duplicate()
			_begin()


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, left = maxf(0.0, _left - GRACE if _phase == "doba" else _left), since = _since(),
			beat = _beat, matches = _matches(), history = _history.duplicate(), ban = _banned,
			last = _last.duplicate(), answered = [_moves[0] != "", _moves[1] != ""]}
	if who != PC:
		v.allowed = _allowed(who)
		v.cramp = _cramps[who]
		if _moves[who] != "":
			v.mine = _moves[who]
	if _phase == "ukazka" or _phase == "konec":
		v.moves = _moves.duplicate()
		v.cramps = _cramps.duplicate()
	return v


func result() -> Dictionary:
	return {success = _matches() >= NEED} if _phase == "konec" and _left <= 0.0 else {}


func _matches() -> int:
	return _history.count(true)


func _since() -> float:
	match _phase:
		"doba": return BEAT + GRACE - maxf(0.0, _left)
		"ukazka": return BEAT + GRACE + SHOW - maxf(0.0, _left)
	return 0.0


func _allowed(player: int) -> Array[String]:
	return MOVES.filter(func(m: String) -> bool: return m not in [_banned, _cramps[player], _last[player]])


func _begin() -> void:
	_phase = "doba"
	_left = BEAT + GRACE
	_moves = ["", ""]
	while true:
		_banned = MOVES[rng.randi() % MOVES.size()]
		for p in 2:
			_cramps[p] = MOVES[rng.randi() % MOVES.size()] if rng.randf() < CRAMP else ""
			# Co nejde tak jako tak, to se křečí nehlásí.
			if _cramps[p] in [_banned, _last[p]]:
				_cramps[p] = ""
		var other := _allowed(1)
		if _allowed(0).any(func(m: String) -> bool: return other.has(m)):
			return
