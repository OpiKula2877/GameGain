extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 1.2, round = 0, matches = 0, ready = [false, false]}
	var look := v.merged({phase = "ukaz", left = 1.0, count = 47}, true)
	var choice := v.merged({phase = "volba", left = 6.0, ready = [true, false]}, true)
	var up := v.merged({phase = "odhaleni", left = 4.0, count = 47, values = [52, 46], ready = [true, true], hit = true, why = "", matches = 1}, true)
	var hit := up.merged({left = 1.7}, true)
	var second := v.merged({phase = "ukaz", left = 1.0, round = 1, matches = 1, count = 90}, true)
	var miss := up.merged({left = 1.7, round = 1, count = 90, values = [61, 95], hit = false, why = "daleko"}, true)
	var third := v.merged({phase = "ukaz", left = 1.0, round = 2, matches = 1, count = 15}, true)
	var asleep := up.merged({left = 1.7, round = 2, count = 15, values = [15, -1], hit = false, why = "nic"}, true)
	var lost := asleep.merged({phase = "konec", left = 1.0, values = [15, 24], why = "daleko"}, true)
	var won := up.merged({phase = "konec", left = 1.0, round = 1, matches = 2, count = 15, values = [14, 15]}, true)
	return [moment(v, 1.0, {start = 71}, {start = 22}), moment(look, 1.2, {start = 71}, {start = 22}),
			moment(choice, 0.6, {start = 71, mine = 52}, {start = 22, mine = 33}), moment(up, 0.6, {start = 71, mine = 52}, {start = 22, mine = 46}),
			moment(hit, 0.5, {start = 71, mine = 52}, {start = 22, mine = 46}), moment(second, 1.2, {start = 18}, {start = 88}),
			moment(miss, 1.1, {start = 18, mine = 61}, {start = 88, mine = 95}), moment(third, 1.2, {start = 90}, {start = 12}),
			moment(asleep, 1.1, {start = 90, mine = 15}, {start = 12}), moment(lost, 1.2, {start = 90, mine = 15}, {start = 12, mine = 24}),
			moment(won, 1.2, {start = 90, mine = 14}, {start = 12, mine = 15})]


## Robot hejno nevidí, tak tipuje kolem prostředka. Občas potvrdí.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "volba" or rng.randf() > 0.12:
		return {}
	if not view.has("mine"):
		return {value = rng.randi_range(25, 45), live = true}
	return {value = view.mine, done = true} if rng.randf() < 0.4 else {value = clampi(view.mine + rng.randi_range(-3, 3), 0, 150), live = true}
