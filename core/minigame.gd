class_name Minigame
extends RefCounted
## Rozhraní minihry. Logika bez grafiky, náhoda jen z ctx.rng.

const PC := -1

var rng: RandomNumberGenerator
## Trvalá paměť minihry mezi koly i partiemi. Číslo hráče ukládej pod klíč last_*,
## při prohození telefonů se přečísluje.
var memory := {}
var handicap: Array[float] = [0.0, 0.0]
## Kdo hraje, když je to aktivita pro jednoho (kind = "solo").
var active_player := 0


## controls říká, čím se hra ovládá: joystick, tlacitko, podrzeni, svih, tah, naklon, vyber,
## kolecko, posuvnik nebo klepani.
## Nepovinné landscape = true otočí telefon na celou hru na šířku. Platí pro každou hru s joystickem,
## hry na jeden palec a mřížky obrázků zůstávají na výšku.
## kind je duel, coop, nebo solo (políčko Aktivita). maps je seznam map, na kterých se hra objeví,
## bez něj se hraje všude.
func info() -> Dictionary:
	return {id = "", title = "", kind = "duel", controls = [], rules = ""}


func setup(ctx: Dictionary) -> void:
	rng = ctx.rng
	memory = ctx.get("data", {})
	handicap = ctx.get("handicap", handicap)
	active_player = ctx.get("player", 0)


func handle_input(_player: int, _data: Dictionary) -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Co smí vidět hráč, nebo PC. Tajemství druhého sem nepatří.
func view_for(_who: int) -> Dictionary:
	return {}


## Prázdné, dokud se hraje. Potom {winner = 0 | 1 | -1} nebo {success = bool}.
## Aktivita pro jednoho vrací {points = 0 až 3}.
## Navíc může být clubs = [Palice hráče 0, Palice hráče 1] za mimořádný výkon.
func result() -> Dictionary:
	return {}


## Bezpečné čtení čísla ze vstupu telefonu.
static func number(data: Dictionary, key: String, default: float) -> float:
	var v: Variant = data.get(key)
	if (v is int or v is float) and is_finite(v):
		return clampf(v, -1e6, 1e6)
	return default


## Směr z joysticku {x, y}. Délka nejvýš 1, i kdyby telefon tvrdil něco jiného.
static func direction(data: Dictionary) -> Vector2:
	return Vector2(number(data, "x", 0.0), number(data, "y", 0.0)).limit_length(1.0)


## Zamíchaná kopie. Array.shuffle() bere náhodu mimo ctx.rng, proto se nepoužívá.
static func shuffled(list: Array, random: RandomNumberGenerator) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var x: Variant = out[i]
		out[i] = out[j]
		out[j] = x
	return out
