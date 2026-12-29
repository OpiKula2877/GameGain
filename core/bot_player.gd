class_name BotPlayer
extends RefCounted
## Hráč, za kterého hraje počítač. Odehraje všechno, co by člověk dělal na telefonu.

const SKILLS := {lehky = 0.3, stredni = 0.6, tezky = 0.9}
## Kolik sekund nechá obrazovku být, než něco udělá. Ať je vidět, co se děje.
const PATIENCE := {figurky = 0.0, hod = 1.2, stanek = 1.6, huliva = 1.4, vysledek_hulivy = 2.6, pravidla = 1.5}

var _me: int
var _skill: float
var _rng := RandomNumberGenerator.new()
var _until_next := 0.0
var _step := -1
var _waited := 0.0
var _game: Minigame
var _brain: MinigameBot


func _init(player: int, skill: float, seed: int) -> void:
	_me = player
	_skill = skill
	_rng.seed = seed


static func skill_of(level: String) -> float:
	return SKILLS.get(level, SKILLS.stredni)


## Jako parťák v kooperaci je slušný i lehký bot, jinak by s ním nešlo vyhrát.
static func skill_for(kind: String, skill: float) -> float:
	return lerpf(0.55, 1.0, skill) if kind == "coop" else skill


## Vrátí akce pro GameFlow.act. Volá se každý snímek, kdy hra na něco čeká.
func think(flow: GameFlow, delta: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flow.is_halted():
		return out
	if flow.step != _step:
		_step = flow.step
		_waited = 0.0
	_waited += delta
	_until_next -= delta
	if _until_next > 0.0:
		return out
	_until_next = maxf(0.0, _until_next + (_brain.pace() if flow.phase == "minihra" and _brain else 0.1))
	for action in _answer(flow, flow.view_for(_me)):
		out.append(action.merged({step = flow.step}))
	return out


func _answer(flow: GameFlow, view: Dictionary) -> Array[Dictionary]:
	match view.screen:
		"figurky" when view.mine == "" and view.taken != "":
			return _when("figurky", {a = "figurka", id = _pawn(view.taken)})
		"hod":
			return _when("hod", {a = "hod"})
		"stanek":
			return _when("stanek", {a = "koupit", ano = view.missing == 0})
		"huliva":
			return _when("vysledek_hulivy", {a = "huliva_konec"}) if view.rolled else _when("huliva", {a = "huliva_hod"})
		"pravidla" when not view.ready:
			return _when("pravidla", {a = "pripraven"})
		"minihra":
			return _play(flow, view)
	return []


func _when(what: String, action: Dictionary) -> Array[Dictionary]:
	return [action] if _waited >= PATIENCE[what] else [] as Array[Dictionary]


func _pawn(taken: String) -> String:
	var free: Array = Data.read("postavy").filter(func(p: Dictionary) -> bool: return p.id != taken)
	return free[_rng.randi() % free.size()].id


func _play(flow: GameFlow, view: Dictionary) -> Array[Dictionary]:
	if _game != flow.minigame:
		_game = flow.minigame
		var skill := skill_for(_game.info().kind, _skill)
		_brain = MinigameBot.of(view.id, _me, skill, _rng.randi()) if MinigameBot.exists(view.id) else null
	var out: Array[Dictionary] = []
	if _brain:
		for data: Dictionary in _brain.act(view.game, flow.minigame.view_for(Minigame.PC)):
			out.append({a = "vstup", data = data})
	return out
