extends Minigame
## Pojistky: elektrikář vidí skříň, druhý obrázkový návod. Mluvit se smí a musí.
##
## Vstup elektrikáře: {cut = barva}, {set = [4× bool]}, {press = obrázek}.
## Pohled: ready_in, left, electrician, solved (0 až 3), errors, kind (druh modulu), wrong (zbytek
## bliknutí po chybě), done_in (zbytek pauzy po vyřešení), over.
## Elektrikář má box: {kind, sign, wires} | {kind, sign, switches} | {kind, buttons, pressed}.
## Druhý má book: {draty = {značka: barva}, jistice = {značka: [4× bool]}, tlacitka = [řádky obrázků]}.
## U tlačítek platí řádek, ve kterém jsou všechny 4 obrázky, mačkají se v jeho pořadí.

const READY := 1.5
const SECONDS := 60.0
const SHOW_SECONDS := 2.8
const MODULES := 3
const MAX_ERRORS := 2
const NEXT_SECONDS := 1.2
const WRONG_SECONDS := 0.8
const KINDS: Array[String] = ["draty", "jistice", "tlacitka"]
const COLORS: Array[String] = ["cervena", "modra", "zluta", "zelena", "bila"]
## Značky a obrázky tlačítek. Podobné věci schválně, ať se musí popisovat.
const SIGNS: Array[String] = ["kapr", "babka", "kaktus", "houba", "gauc", "mina"]
const BUTTONS: Array[String] = ["kaktus", "houba", "revolver", "gauc", "mina", "sud", "koule", "mince", "baret",
		"lucerna", "kostka", "kapr", "babka", "kamen"]
const LINES := 4
const LINE_LENGTH := 6

var _time := -READY
var _electrician := 0
var _book := {}
var _boxes: Array[Dictionary] = []
var _solved := 0
var _errors := 0
var _wrong := 0.0
var _done_in := 0.0
var _over := -1.0


func info() -> Dictionary:
	return {id = "pojistky", title = "Pojistky", kind = "coop", controls = ["vyber"], talk = true,
			rules = "Jeden vidí skříň, druhý návod. Mluvte spolu! 3 moduly za minutu, nejvýš 2 chyby."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_electrician = 1 - int(memory.last_electrician) if memory.has("last_electrician") else rng.randi() % 2
	memory.last_electrician = _electrician
	_write_book()
	for kind: String in _shuffled(KINDS):
		_boxes.append(_box(kind))


func handle_input(player: int, data: Dictionary) -> void:
	if player != _electrician or _time < 0.0 or _over >= 0.0 or _wrong > 0.0 or _done_in > 0.0:
		return
	var box := _boxes[_solved]
	match box.kind:
		"draty":
			if data.get("cut") is String and box.wires.has(data.cut):
				_answer(data.cut == _book.draty[box.sign])
		"jistice":
			var set: Variant = data.get("set")
			if set is Array and set.size() == 4 and set.all(func(x: Variant) -> bool: return x is bool):
				box.switches = set.duplicate()
				_answer(set == _book.jistice[box.sign])
		"tlacitka":
			if data.get("press") is String and box.buttons.has(data.press) and not box.pressed.has(data.press):
				_press(box, data.press)


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	_wrong = maxf(0.0, _wrong - delta)
	if _done_in > 0.0:
		_done_in -= delta
		if _done_in <= 0.0:
			_done_in = 0.0
			_solved += 1
	if _solved >= MODULES or _errors > MAX_ERRORS or (_time >= SECONDS and _done_in <= 0.0):
		_over = 0.0


func view_for(who: int) -> Dictionary:
	var now := mini(_solved, MODULES - 1)
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			electrician = _electrician, solved = _solved, errors = _errors, kind = _boxes[now].kind,
			wrong = _wrong, done_in = _done_in, over = _over >= 0.0}
	if who == _electrician:
		v.box = _boxes[now].duplicate(true)
		# Pořadí tlačítek je tajemství návodu.
		v.box.erase("order")
	elif who != PC:
		v.book = _book
	return v


func result() -> Dictionary:
	return {success = _solved >= MODULES} if _over >= SHOW_SECONDS else {}


func _press(box: Dictionary, button: String) -> void:
	var order: Array = box.order
	if button != order[box.pressed.size()]:
		box.pressed.clear()
		_answer(false)
		return
	box.pressed.append(button)
	if box.pressed.size() == order.size():
		_answer(true)


func _answer(right: bool) -> void:
	if right:
		_done_in = NEXT_SECONDS
	else:
		_errors += 1
		_wrong = WRONG_SECONDS


func _write_book() -> void:
	var wires := {}
	var switches := {}
	for i in SIGNS.size():
		wires[SIGNS[i]] = COLORS[rng.randi() % COLORS.size()]
		var pattern: Array[bool] = []
		while pattern.is_empty() or switches.values().has(pattern) or not pattern.has(true):
			pattern = [rng.randf() < 0.5, rng.randf() < 0.5, rng.randf() < 0.5, rng.randf() < 0.5]
		switches[SIGNS[i]] = pattern
	var lines := []
	for i in LINES:
		lines.append(_shuffled(BUTTONS).slice(0, LINE_LENGTH))
	_book = {draty = wires, jistice = switches, tlacitka = lines}


func _box(kind: String) -> Dictionary:
	var sign := SIGNS[rng.randi() % SIGNS.size()]
	if kind == "draty":
		var wires := _shuffled(COLORS.filter(func(c: String) -> bool: return c != _book.draty[sign])).slice(0, 3)
		wires.append(_book.draty[sign])
		return {kind = kind, sign = sign, wires = _shuffled(wires)}
	if kind == "jistice":
		return {kind = kind, sign = sign, switches = [false, false, false, false]}
	# Čtveřice musí ukazovat na jediný řádek návodu.
	while true:
		var line: Array = _book.tlacitka[rng.randi() % LINES]
		var chosen := _shuffled(line).slice(0, 4)
		var fits := func(l: Array) -> bool: return chosen.all(func(b: String) -> bool: return l.has(b))
		if _book.tlacitka.filter(fits).size() == 1:
			return {kind = kind, buttons = chosen, pressed = [],
					order = line.filter(func(b: String) -> bool: return chosen.has(b))}
	return {}


func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = out[i]
		out[i] = out[j]
		out[j] = x
	return out
