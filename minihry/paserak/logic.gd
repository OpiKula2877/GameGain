extends Minigame
## Pašerák: oba schovají zboží do jedné ze 3 tašek a na jednu ukážou, třeba falešně. Pak oba
## prohledají jednu soupeřovu tašku.
##
## Nalezené zboží boduje celníkovi, propašované pašerákovi. Jakmile jde o ukázanou tašku (zboží
## v ní bylo, nebo ji celník otevřel), hraje se o 2 body, jinak o 1. S touhle sazbou se nevyplatí
## žádná neměnná taktika. Dva body jen za propašovanou pravdu by vyhrávaly tomu, kdo pořád říká pravdu.
##
## Vstup: {hide = 0 až 2} (jde měnit), {point = 0 až 2} (potvrdí), {search = 0 až 2}.
## Pohled: phase "schovani" | "hledani" | "rentgen" | "konec", left, total, round, scores, ready, od
## hledání pointed (-1 = mlčí), v rentgenu hidden, searched (-1 = nehledá) a gain. Na telefonu navíc
## vlastní mine, my_point a my_search, -1 = ještě nic.

const ROUNDS := 3
const HIDE_SECONDS := 9.0
const SEARCH_SECONDS := 7.0
const SHOW_SECONDS := 5.6
const END_SECONDS := 3.6
## Když mají oba hotovo, zbude jen chvilka na nadechnutí.
const BREATH := 0.7
## Kdy v rentgenu je vidět, co v tašce bylo. Do té doby mlčí i telefony.
const REVEAL := 2.3
## Co se v kterém kole pašuje, názvy obrázků bez vec_.
const GOODS: Array[String] = ["trpaslik", "petarda", "konopi"]

var _phase := "schovani"
var _left := HIDE_SECONDS
var _round := 0
var _hidden: Array[int] = [-1, -1]
var _pointed: Array[int] = [-1, -1]
var _searched: Array[int] = [-1, -1]
var _gain: Array[int] = [0, 0]
var _scores: Array[int] = [0, 0]


func info() -> Dictionary:
	return {id = "paserak", title = "Pašerák", kind = "duel", controls = ["vyber"],
			rules = "Schovej zboží do tašky a na jednu ukaž, klidně falešně. Pak hledej u soupeře. Kolem ukázané tašky jde o dva body."}


func handle_input(player: int, data: Dictionary) -> void:
	if _phase == "schovani" and _pointed[player] < 0:
		var hide := _bag(data, "hide")
		if hide >= 0:
			_hidden[player] = hide
		var point := _bag(data, "point")
		if point >= 0 and _hidden[player] >= 0:
			_pointed[player] = point
			_hurry(_pointed)
	elif _phase == "hledani" and _searched[player] < 0:
		_searched[player] = _bag(data, "search")
		_hurry(_searched)


func tick(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		"schovani":
			_open_search()
		"hledani":
			_show()
		"rentgen":
			if _round >= ROUNDS - 1:
				_phase = "konec"
				_left = END_SECONDS
			else:
				_round += 1
				_deal()


func view_for(who: int) -> Dictionary:
	var waiting := _pointed if _phase == "schovani" else _searched
	var v := {phase = _phase, left = maxf(0.0, _left), total = _seconds(), round = _round,
			scores = _scores.duplicate(), ready = [waiting[0] >= 0, waiting[1] >= 0]}
	if _phase != "schovani":
		v.pointed = _pointed.duplicate()
	if _phase == "rentgen" or _phase == "konec":
		v.merge({hidden = _hidden.duplicate(), searched = _searched.duplicate(), gain = _gain.duplicate()})
	if who != PC:
		v.merge({mine = _hidden[who], my_point = _pointed[who], my_search = _searched[who]})
	return v


func result() -> Dictionary:
	if _phase != "konec" or _left > 0.0:
		return {}
	return {winner = leader(_scores)}


static func leader(scores: Array) -> int:
	return -1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1)


## Je v pohledu už vidět, co v taškách bylo?
static func revealed(view: Dictionary) -> bool:
	return view.phase == "konec" or (view.phase == "rentgen" and view.left <= SHOW_SECONDS - REVEAL)


## Body, které smí být vidět. Nový zisk se přičte, až ho rentgen ukáže.
static func shown_scores(view: Dictionary) -> Array:
	if view.phase != "rentgen" or revealed(view):
		return view.scores
	return [view.scores[0] - view.gain[0], view.scores[1] - view.gain[1]]


## O kolik bodů se hraje u jednoho pašeráka.
static func stake(hidden: int, pointed: int, searched: int) -> int:
	return 2 if pointed >= 0 and (pointed == hidden or pointed == searched) else 1


func _seconds() -> float:
	return {schovani = HIDE_SECONDS, hledani = SEARCH_SECONDS, rentgen = SHOW_SECONDS, konec = END_SECONDS}[_phase]


func _hurry(done: Array[int]) -> void:
	if not done.has(-1):
		_left = minf(_left, BREATH)


func _deal() -> void:
	_phase = "schovani"
	_left = HIDE_SECONDS
	_hidden = [-1, -1]
	_pointed = [-1, -1]
	_searched = [-1, -1]


func _open_search() -> void:
	_phase = "hledani"
	_left = SEARCH_SECONDS
	for p in 2:
		if _hidden[p] < 0:
			_hidden[p] = rng.randi() % 3


func _show() -> void:
	_phase = "rentgen"
	_left = SHOW_SECONDS
	_gain = [0, 0]
	for p in 2:
		var officer := 1 - p
		var points := stake(_hidden[p], _pointed[p], _searched[officer])
		_gain[officer if _searched[officer] == _hidden[p] else p] += points
	for p in 2:
		_scores[p] += _gain[p]


static func _bag(data: Dictionary, key: String) -> int:
	var v: Variant = data.get(key)
	return v if v is int and v >= 0 and v <= 2 else -1
