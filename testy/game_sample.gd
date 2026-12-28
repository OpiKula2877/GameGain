class_name GameSample
extends RefCounted
## Vzorek minihry pro snímky, náhodné zkoušky a roboty. Potomek je v testy/hry/<id>.gd.


static func of(id: String) -> GameSample:
	var path := "res://testy/hry/%s.gd" % id
	return load(path).new() if ResourceLoader.exists(path) else null


## Typické chvíle: [{pc = pohled PC, phones = [pohled 0, pohled 1], wait = sekundy do snímku}].
func moments() -> Array:
	return []


## Uvěřitelný vstup hráče podle toho, co vidí na telefonu. Prázdný slovník znamená nic.
func input(_rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	return {}


## Chvíle, ve které telefony vidí totéž co PC, případně něco navíc.
static func moment(pc: Dictionary, wait: float, extra_0 := {}, extra_1 := {}) -> Dictionary:
	return {pc = pc, phones = [pc.merged(extra_0, true), pc.merged(extra_1, true)], wait = wait}
