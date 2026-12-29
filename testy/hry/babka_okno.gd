extends GameSample
## Chvíle vznikají ze skutečné hry dvou robotů, některé se jen přistrčí.

const Logic := preload("res://minihry/babka_okno/logic.gd")
const DT := 1.0 / 60.0

var _g: Minigame
var _bots: Array[BabkaOknoBot] = []


func moments() -> Array:
	_new(3)
	_play(1.4)
	var out := [_now(1.2)]
	_until("klid")
	_play(1.8)
	out.append(_now(0.8))
	_until("varovani")
	_play(0.25)
	out.append(_now(0.45))
	_until("kouka")
	_g._pos.assign([34.0, 41.0])
	_g._held.assign([-1.0, -1.0])
	out.append(_now(0.9))
	_until("klid")
	_until("kouka")
	_g._pos.assign([52.0, 63.0])
	_play(0.25)
	_g._held[0] = -1.0
	out.append(_now(0.2))
	_g._catch(1)
	out.append(_now(0.35))
	_until("klid")
	_g._pos.assign([82.0, 71.0])
	_play(1.2)
	out.append(_now(0.8))
	_g._pos[0] = 99.9
	_until("konec")
	out.append(_now(0.5))
	_play(2.0)
	out.append(_now(2.2))
	_end([48.0, 66.0])
	out.append(_now(2.2))
	_end([60.0, 60.0])
	out.append(_now(2.2))
	return out


func _end(pos: Array) -> void:
	_g._over = -1.0
	_g._pos.assign(pos)
	_g._time = Logic.SECONDS
	_g.tick(DT * 1.5)
	_g.tick(2.0)


func _new(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [BabkaOknoBot.new(0, 0.7, seed), BabkaOknoBot.new(1, 0.7, seed)]


func _play(seconds: float) -> void:
	for i in roundi(seconds / DT):
		_step()


func _until(phase: String) -> void:
	for i in 60 * 60:
		if _g.view_for(Minigame.PC).phase == phase:
			return
		_step()


func _step() -> void:
	var v := _g.view_for(Minigame.PC)
	for b in _bots:
		for data in b.play(v, DT):
			_g.handle_input(b.me, data)
	_g.tick(DT)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


## Robot babku nevidí, takže se plíží naslepo, ale poctivě se ozývá.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra":
		return {}
	var roll := rng.randf()
	if roll < 0.12:
		return {hold = true, t = view.time}
	if roll < 0.17:
		return {hold = false, t = view.time}
	return {hold = true, beat = true, t = view.time, live = true} if roll < 0.7 else {}
