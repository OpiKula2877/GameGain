class_name SecretChoice
extends RefCounted
## Oba tajně vybírají ze stejné nabídky, pak se volby odhalí a spočítají se shody.
## Fáze: "volba", "odhaleni", "konec". Každý telefon má jiné pořadí a na žádném místě nemají oba
## totéž, takže domluva „vždycky první zleva“ nefunguje.

var phase := "volba"
var index := 0
var points := 0
## Co kdo zvolil, [] znamená nic.
var choices: Array = [[], []]
## Body z posledního odhalení.
var gain := 0
## Kolik věcí se vybírá najednou.
var count := 1
## Nejvíc bodů za jedno kolo. Podle něj se pozná, že už to nejde stihnout.
var best := 1
## Body za dvojici voleb. Obě jsou neprázdné.
var score: Callable = func(a: Array, b: Array) -> int: return 1 if a == b else 0

var _rng: RandomNumberGenerator
var _rounds: int
var _need: int
var _seconds: float
var _show_seconds: float
var _left: float
var _orders: Array = [[], []]


func _init(rng: RandomNumberGenerator, rounds: int, need: int, seconds: float, show_seconds: float) -> void:
	_rng = rng
	_rounds = rounds
	_need = need
	_seconds = seconds
	_show_seconds = show_seconds
	_left = seconds


## Nabídka pro další kolo. Volá se v setup() a pokaždé, když tick() vrátí "kolo".
func offer(ids: Array[String]) -> void:
	_orders[0] = Minigame.shuffled(ids, _rng)
	_orders[1] = _other_order(_orders[0])


func _other_order(first: Array) -> Array:
	for i in 40:
		var out := Minigame.shuffled(first, _rng)
		if range(first.size()).all(func(k: int) -> bool: return out[k] != first[k]):
			return out
	return first.slice(1) + first.slice(0, 1)


## Vstup z telefonu {pick = [id, …]}, přesně jak ho hlásí PictureGrid.
func handle(player: int, data: Dictionary) -> void:
	var pick: Variant = data.get("pick")
	if phase != "volba" or choices[player] != [] or not pick is Array or pick.size() != count:
		return
	for i in count:
		if not pick[i] is String or not _orders[0].has(pick[i]) or pick.find(pick[i]) != i:
			return
	choices[player] = pick.duplicate()
	if not choices.has([]):
		_reveal()


## Vrátí, co se právě stalo: "odhaleni", "kolo", "konec" nebo "".
func tick(delta: float) -> String:
	_left -= delta
	if _left > 0.0 or phase == "konec":
		return ""
	if phase == "volba":
		_reveal()
		return "odhaleni"
	if points >= _need or points + (_rounds - index - 1) * best < _need:
		phase = "konec"
		return "konec"
	index += 1
	choices = [[], []]
	gain = 0
	phase = "volba"
	_left = _seconds
	return "kolo"


func _reveal() -> void:
	gain = 0 if choices.has([]) else int(score.call(choices[0], choices[1]))
	points += gain
	phase = "odhaleni"
	_left = _show_seconds


## Cizí volba je v pohledu až po odhalení, pořadí obrázků zná jen vlastní telefon.
func view(who: int) -> Dictionary:
	var v := {phase = phase, index = index, rounds = _rounds, points = points, need = _need,
			left = maxf(0.0, _left), total = _seconds if phase == "volba" else _show_seconds,
			answered = [choices[0] != [], choices[1] != []]}
	if who != Minigame.PC:
		v.order = _orders[who].duplicate()
		v.mine = choices[who].duplicate()
	if phase != "volba":
		v.choices = choices.duplicate(true)
		v.gain = gain
	return v


func result() -> Dictionary:
	return {success = points >= _need} if phase == "konec" else {}
