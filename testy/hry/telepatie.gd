extends GameSample


func moments() -> Array:
	var v := {phase = "otazka", q = "Co by Huliva řekl policajtovi při silniční kontrole?", index = 2, matches = 1,
			left = 9.0, options = ["Dobrý den, pane učiteli", "To není moje, to je kapra", "Jaká silnice?", "Máte něco k jídlu?"],
			answered = [true, false]}
	return [moment(v, 1.5, {mine = 2}), moment(v.merged({phase = "odhaleni", choices = [2, 2], matches = 2}, true), 0.5, {mine = 2}, {mine = 2}),
		moment(v, 0.3), moment(v.merged({phase = "odhaleni", choices = [0, 3]}, true), 1.5, {mine = 0}, {mine = 3})]


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	return {choice = rng.randi() % 4}
