extends Minigame
## Telepatie: oba tajně volí stejnou odpověď. Stačí 3 shody z 5.

const QUESTIONS := 5
const NEED := 3
const SECONDS := 12.0
const SHOW_SECONDS := 3.0

var _questions: Array = []
var _index := 0
var _phase := "otazka"
var _left := SECONDS
var _choice: Array[int] = [-1, -1]
var _matches := 0


func info() -> Dictionary:
	return {id = "telepatie", title = "Telepatie", kind = "coop", controls = ["vyber"],
			rules = "Oba tajně vyberte stejnou odpověď. Nemluvit, nemrkat. Stačí 3 shody z 5."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var all: Array = Data.read("telepatie")
	var used: Array = memory.get_or_add("used", [])
	if all.size() - used.size() < QUESTIONS:
		used.clear()
	while _questions.size() < QUESTIONS:
		var i := rng.randi() % all.size()
		if not used.has(i):
			used.append(i)
			_questions.append(all[i])


func handle_input(player: int, data: Dictionary) -> void:
	var c := int(number(data, "choice", -1))
	if _phase != "otazka" or c < 0 or c > 3 or _choice[player] >= 0:
		return
	_choice[player] = c
	if not _choice.has(-1):
		_reveal()


func tick(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	if _phase == "otazka":
		_reveal()
	elif _phase == "odhaleni":
		var misses := _index + 1 - _matches
		if _matches >= NEED or misses > QUESTIONS - NEED:
			_phase = "konec"
			return
		_index += 1
		_choice = [-1, -1]
		_phase = "otazka"
		_left = SECONDS


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, q = _questions[_index].q, options = _questions[_index].a,
			index = _index, matches = _matches, left = maxf(0.0, _left),
			answered = [_choice[0] >= 0, _choice[1] >= 0]}
	if who != PC and _choice[who] >= 0:
		v.mine = _choice[who]
	if _phase != "otazka":
		v.choices = _choice.duplicate()
	return v


func result() -> Dictionary:
	return {success = _matches >= NEED} if _phase == "konec" else {}


func _reveal() -> void:
	if _choice[0] >= 0 and _choice[0] == _choice[1]:
		_matches += 1
	_phase = "odhaleni"
	_left = SHOW_SECONDS
