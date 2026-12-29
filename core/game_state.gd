class_name GameState
## Celý stav partie, který jde uložit a načíst.

const VERSION := 1
const DEFAULTS := {length = 45, interval = 1, cap = 10, handicap = true, map = "sidliste", bot = "stredni"}

var settings := {}
var players: Array[PlayerState] = []
var board: Board
var round := 0
var current := 0
var starter := 0
## Pro každý stánek seznam hráčů, kteří v něm už koupili.
var stand_bought: Array = []
var used_minigames: Array[String] = []
var used_activities: Array[String] = []
## Paměť miniher mezi koly, například kdo naposledy maloval.
var minigame_memory := {}
## Čí telefon hraje za kterého hráče, ať se po obnovení neprohodí.
var tokens: Array[String] = ["", ""]
var rng := RandomNumberGenerator.new()


static func create(custom: Dictionary, seed: int) -> GameState:
	var s := GameState.new()
	s.settings = DEFAULTS.merged(custom, true)
	s.rng.seed = seed
	s.players = [PlayerState.new(), PlayerState.new()]
	s.board = Board.generate(s.settings.length, s.rng)
	for i in s.board.stands.size():
		s.stand_bought.append([])
	return s


func to_dict() -> Dictionary:
	return {
		version = VERSION,
		settings = settings.duplicate(),
		players = players.map(func(p): return p.to_dict()),
		fields = Array(board.fields), stands = Array(board.stands),
		round = round, current = current, starter = starter,
		stand_bought = stand_bought.duplicate(true),
		used_minigames = Array(used_minigames), used_activities = Array(used_activities),
		minigame_memory = minigame_memory.duplicate(true),
		tokens = Array(tokens), seed = rng.seed, rng_state = rng.state,
	}


static func from_dict(d: Dictionary) -> GameState:
	if d.get("version") != VERSION:
		return null
	var s := GameState.new()
	s.settings = d.settings
	# Starší uložené partie vznikly, když byl jedinou mapou kopec.
	if not s.settings.has("map"):
		s.settings.map = "kopec"
	for p in d.players:
		s.players.append(PlayerState.from_dict(p))
	s.board = Board.new()
	s.board.fields.assign(d.fields)
	s.board.stands.assign(d.stands)
	s.round = d.round
	s.current = d.current
	s.starter = d.starter
	s.stand_bought = d.stand_bought
	s.used_minigames.assign(d.used_minigames)
	s.used_activities.assign(d.get("used_activities", []))
	s.minigame_memory = d.minigame_memory
	s.tokens.assign(d.get("tokens", ["", ""]))
	s.rng.seed = d.seed
	s.rng.state = d.rng_state
	return s
