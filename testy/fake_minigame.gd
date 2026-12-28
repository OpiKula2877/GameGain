class_name FakeMinigame
extends Minigame
## Falešná minihra pro testy. Výsledek určí první vstup.

var kind := "duel"
var time := 0.0
var _result := {}
var inputs: Array = []


func info() -> Dictionary:
	return {id = "falesna", title = "Falešná", kind = kind, rules = "Kdo dřív klepne, vyhrál."}


func handle_input(player: int, data: Dictionary) -> void:
	inputs.append([player, data])
	if data.has("win"):
		_result = {winner = player} if kind == "duel" else {success = true}
	elif data.has("draw"):
		_result = {winner = -1}
	elif data.has("points"):
		_result = {points = data.points}
	elif data.has("fail"):
		_result = {success = false}


func tick(delta: float) -> void:
	time += delta


func view_for(who: int) -> Dictionary:
	return {time = time, who = who}


func result() -> Dictionary:
	return _result
