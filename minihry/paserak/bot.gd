extends MinigameBot
## Bot na Pašeráka: schovává náhodně a blafuje. Lepší bot si pamatuje, jak často lže a věří soupeř.
##
## U ukázané tašky jde o 2 body, jinde o 1. Vyrovnaně se hraje, když se pravda říká i věří ve třetině
## případů. Kdo se od toho odchýlí, na toho se dá hrát.

const FAIR := 1.0 / 3.0

var _round := -1
var _truth := false
var _trust := false
## Co se vidělo v rentgenu: kolikrát soupeř ukázal pravdu, kolikrát věřil, a z kolika.
var _told := 0
var _believed := 0
var _seen := 0
var _counted := -1


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	match phone.phase:
		"schovani":
			if phone.round != _round:
				_round = phone.round
				_plan()
			if phone.mine < 0:
				return [{hide = _rng.randi() % 3}] if _thought([_round, "schovej"], 0.8, 2.2) else []
			if phone.my_point < 0 and _thought([_round, "ukaz"], 0.8, 2.4):
				return [{point = phone.mine if _truth else _other(phone.mine)}]
		"hledani":
			if phone.my_search < 0 and _thought([_round, "hledej"], 1.2, 3.2):
				var shown: int = phone.pointed[1 - me]
				return [{search = _rng.randi() % 3 if shown < 0 else (shown if _trust else _other(shown))}]
		"rentgen":
			if _counted != phone.round:
				_counted = phone.round
				_remember(phone)
	return []


func _plan() -> void:
	# Začátečník je upřímný a důvěřivý. Mistr hádá, jaký je soupeř, a odhad po každém kole opraví.
	var truth := 0.65
	var trust := 0.65
	if _chance(_skill):
		truth = 0.12 if _guess(_believed) > FAIR else 0.7
		trust = 0.85 if _guess(_told) > FAIR else 0.12
	_truth = _chance(truth)
	_trust = _chance(trust)


## Než se něco ví, počítá se soupeřem, který říká pravdu a věří skoro v půlce případů.
func _guess(times: int) -> float:
	return (times + 0.9) / (_seen + 2.0)


func _remember(phone: Dictionary) -> void:
	var rival := 1 - me
	if phone.pointed[rival] < 0 or phone.pointed[me] < 0:
		return
	_seen += 1
	_told += int(phone.pointed[rival] == phone.hidden[rival])
	_believed += int(phone.searched[rival] == phone.pointed[me])


func _other(bag: int) -> int:
	return (bag + 1 + _rng.randi() % 2) % 3
