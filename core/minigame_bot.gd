class_name MinigameBot
extends RefCounted
## Robot do jedné minihry pro hru jednoho člověka. Potomek je v minihry/<id>/bot.gd.
##
## Nepodvádí: dostává jen pohled svého telefonu a pohled PC, tedy totéž, na co kouká člověk.
## Obtížnost je 0 až 1, přesnost, postřeh a rozvaha. Náhodu bere z _rng, ne z minihry.

var me := 0

var _skill := 0.6
var _rng := RandomNumberGenerator.new()
var _waiting_for: Variant = null
var _wait_left := 0.0


func _init(player := 0, skill := 0.6, seed := 0) -> void:
	me = player
	_skill = skill
	_rng.seed = seed


static func exists(id: String) -> bool:
	return ResourceLoader.exists(_file(id))


static func of(id: String, player: int, skill: float, seed: int) -> MinigameBot:
	return load(_file(id)).new(player, skill, seed)


static func _file(id: String) -> String:
	return "res://minihry/%s/bot.gd" % id


## Jednou za kolik sekund se volá act().
func pace() -> float:
	return 0.1


## Vrátí vstupy k odeslání, stejné slovníky, jaké posílá telefon.
func act(_phone: Dictionary, _pc: Dictionary) -> Array:
	return []


## Rada pro člověka, podle čeho se s botem sehrát. Telefon ji ukáže u pravidel.
func tip() -> String:
	return ""


# --- Pomůcky pro potomky ---

## Rozmýšlí se: pro každou novou věc (kolo, povel) si vylosuje čekání a pak vrací true.
func _thought(what: Variant, from: float, to: float) -> bool:
	if what != _waiting_for:
		_waiting_for = what
		_wait_left = _rng.randf_range(from, to)
	_wait_left -= pace()
	return _wait_left <= 0.0


## Hodnota mezi začátečníkem a mistrem.
func _between(beginner: float, master: float) -> float:
	return lerpf(beginner, master, _skill)


func _chance(probability: float) -> bool:
	return _rng.randf() < probability


static func _live(way: Vector2) -> Dictionary:
	return {x = way.x, y = way.y, live = true}
