class_name Minigame
extends RefCounted
## Rozhraní minihry. Logika bez grafiky, náhoda jen z ctx.rng.

const PC := -1

var rng: RandomNumberGenerator
## Trvalá paměť minihry mezi koly i partiemi. Číslo hráče ukládej pod klíč last_*,
## při prohození telefonů se přečísluje.
var memory := {}
var handicap: Array[float] = [0.0, 0.0]


## controls říká, čím se hra ovládá: joystick, tlacitko, podrzeni, svih, tah, naklon, vyber,
## kolecko, posuvnik nebo klepani.
func info() -> Dictionary:
	return {id = "", title = "", kind = "duel", controls = [], rules = ""}


func setup(ctx: Dictionary) -> void:
	rng = ctx.rng
	memory = ctx.get("data", {})
	handicap = ctx.get("handicap", handicap)


func handle_input(_player: int, _data: Dictionary) -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Co smí vidět hráč, nebo PC. Tajemství druhého sem nepatří.
func view_for(_who: int) -> Dictionary:
	return {}


## Prázdné, dokud se hraje. Potom {winner = 0 | 1 | -1} nebo {success = bool}.
## Navíc může být clubs = [Palice hráče 0, Palice hráče 1] za mimořádný výkon.
func result() -> Dictionary:
	return {}


## Bezpečné čtení čísla ze vstupu telefonu.
static func number(data: Dictionary, key: String, default: float) -> float:
	var v: Variant = data.get(key)
	if (v is int or v is float) and is_finite(v):
		return clampf(v, -1e6, 1e6)
	return default
