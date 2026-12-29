extends MinigameBot
## Bot na okna: každého nového okna si všimne po své reakci, souseda většinou nechá být.

## Rozsvícení -> {seen, at (kdy klepne), done}
var _plans := {}
var _busy := 0.0


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	_busy -= pace()
	for i: int in phone.windows.size():
		var w: Dictionary = phone.windows[i]
		if w.lit == 0:
			continue
		if not _plans.has(w.lit):
			_plans[w.lit] = {seen = 0.0, at = maxf(0.25, _between(0.95, 0.5) + _rng.randfn() * 0.12), done = false}
		var plan: Dictionary = _plans[w.lit]
		plan.seen += pace()
		if plan.done or plan.seen < plan.at or _busy > 0.0:
			continue
		plan.done = true
		if w.kind == "soused" and _chance(_between(0.7, 0.96)):
			continue
		_busy = 0.18
		return [{at = i, lit = w.lit, ms = roundi(plan.seen * 1000.0)}]
	return []


func pace() -> float:
	return 0.05
