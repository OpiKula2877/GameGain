extends Minigame
## Telepatie: oba tajně volí stejný ze 4 obrázků. Stačí 3 shody z 5.

const PICTURES: Array[String] = ["kaktus", "houba", "konopi", "revolver", "gauc", "mina", "sud", "cednik",
		"koule", "mince", "palice", "baret", "lucerna", "chata", "kostka", "kapr", "babka", "kamen"]
const ROUNDS := 5
const NEED := 3
const SECONDS := 12.0
const SHOW_SECONDS := 3.0

var _sets: Array = []
## Pořadí obrázků na telefonech, ať nestačí dohoda „vždycky první zleva“.
var _orders: Array = [[], []]
var _index := 0
var _phase := "vyber"
var _left := SECONDS
var _choice: Array[String] = ["", ""]
var _matches := 0


func info() -> Dictionary:
	return {id = "telepatie", title = "Telepatie", kind = "coop", controls = ["vyber"],
			rules = "Oba tajně vyberte stejný obrázek. Nemluvit, nemrkat. Stačí 3 shody z 5."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for i in ROUNDS:
		_sets.append(_shuffled(PICTURES).slice(0, 4))
		for order: Array in _orders:
			order.append(_shuffled(_sets[i]))


func handle_input(player: int, data: Dictionary) -> void:
	var c: Variant = data.get("choice")
	if _phase != "vyber" or not c is String or not _sets[_index].has(c) or _choice[player] != "":
		return
	_choice[player] = c
	if not _choice.has(""):
		_reveal()


func tick(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	if _phase == "vyber":
		_reveal()
	elif _phase == "odhaleni":
		var misses := _index + 1 - _matches
		if _matches >= NEED or misses > ROUNDS - NEED:
			_phase = "konec"
			return
		_index += 1
		_choice = ["", ""]
		_phase = "vyber"
		_left = SECONDS


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, options = _sets[_index] if who == PC else _orders[who][_index],
			index = _index, matches = _matches, left = maxf(0.0, _left),
			answered = [_choice[0] != "", _choice[1] != ""]}
	if who != PC and _choice[who] != "":
		v.mine = _choice[who]
	if _phase != "vyber":
		v.choices = _choice.duplicate()
	return v


func result() -> Dictionary:
	return {success = _matches >= NEED} if _phase == "konec" else {}


func _reveal() -> void:
	if _choice[0] != "" and _choice[0] == _choice[1]:
		_matches += 1
	_phase = "odhaleni"
	_left = SHOW_SECONDS


func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = out[i]
		out[i] = out[j]
		out[j] = x
	return out
