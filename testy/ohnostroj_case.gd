class_name OhnostrojCase
extends TestCase
## Společné pomůcky testů ohňostroje: hra, čas a odpaly přes síť.

const Logic := preload("res://minihry/ohnostroj/logic.gd")
const DT := 1.0 / 120.0

var g: Minigame


func _new(seed := 4) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _wait_for(phase: String) -> void:
	for i in 120 * 30:
		if _pc().phase == phase:
			return
		g.tick(DT)
	ok(false, "nikdy: " + phase)


## Odehraje jeden odpal přes síť. Časy jsou skutečné a měří se od začátku čekání na stisk.
## lags = [[nahoru, dolů], [nahoru, dolů]], tedy zpoždění sítě obou telefonů.
func _fire(presses: Array, releases: Array, lags := [[0.0, 0.0], [0.0, 0.0]]) -> void:
	_wait_for("drzeni")
	var round: int = _pc().round
	var mail := []
	for p in 2:
		var up: float = lags[p][0]
		if presses[p] >= 0.0:
			mail.append([presses[p] + up, p, {hold = true, press = 1}])
		if releases[p] >= 0.0:
			mail.append([releases[p] + up, p, {hold = false, ms = roundi((releases[p] - presses[p]) * 1000.0),
					echo = roundi((up + lags[p][1]) * 1000.0)}])
	mail.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var t := 0.0
	while _pc().phase in ["drzeni", "hori"] and _pc().round == round and t < 30.0:
		while not mail.is_empty() and mail[0][0] <= t:
			var m: Array = mail.pop_front()
			g.handle_input(m[1], m[2])
		g.tick(DT)
		t += DT


## Oba zmáčknou v 0,5 s a pustí o tolik vedle, než je zadáno.
func _light(a: float, b: float) -> void:
	_wait_for("drzeni")
	var target: float = _pc().target
	_fire([0.5, 0.5], [0.5 + target + a, 0.5 + target + b])


## Oba drží a hoří to tak dlouho.
func _burning(seconds: float) -> void:
	_wait_for("drzeni")
	for p in 2:
		g.handle_input(p, {hold = true, press = 1})
	_run(seconds)
