extends Minigame
## Malíř a věštec: jeden kreslí tajné slovo, druhý hádá podle obrazu na PC.

const CHOOSE_SECONDS := 10.0
const DRAW_SECONDS := 75.0
const SHOW_SECONDS := 4.0
const INK_SECONDS := 4.0
const MAX_POINTS := 8000
const MAX_GUESS := 40

## Prázdné, "jeden_tah", "otocene" nebo "mizejici".
var twist := ""

var _painter := 0
var _words: Array = []
var _word := ""
var _phase := "vyber"
var _left := CHOOSE_SECONDS
var _time := 0.0
## Tahy jako {points: PackedVector2Array, times: PackedFloat32Array}.
var _strokes: Array[Dictionary] = []
var _locked := false
var _count := 0
var _guesses: Array[String] = []
var _success := false


func info() -> Dictionary:
	return {id = "malir", title = "Malíř a věštec", kind = "coop",
			rules = "Jeden maluje na telefonu, druhý hádá podle obrazu na PC. Mluvit smí jen věštec, malíř trpí mlčky."}


static func pick_twist(from: RandomNumberGenerator) -> String:
	var r := from.randi_range(0, 99)
	if r < 50:
		return ""
	if r < 70:
		return "jeden_tah"
	return "otocene" if r < 85 else "mizejici"


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_painter = 1 - int(memory.last_painter) if memory.has("last_painter") else rng.randi() % 2
	memory.last_painter = _painter
	twist = pick_twist(rng)
	var all: Array = Data.read("slova")
	var used: Array = memory.get_or_add("used", [])
	if all.size() - used.size() < 3:
		used.clear()
	while _words.size() < 3:
		var i := rng.randi() % all.size()
		if not used.has(i):
			used.append(i)
			_words.append(all[i])


func handle_input(player: int, data: Dictionary) -> void:
	if _phase == "vyber" and player == _painter:
		var i := int(number(data, "word", -1))
		if i >= 0 and i < _words.size():
			_start(_words[i])
	elif _phase == "kresleni":
		if player == _painter:
			_paint(data)
		elif data.get("guess") is String:
			_guess(data.guess)


func tick(delta: float) -> void:
	_left -= delta
	_time += delta
	if _left > 0.0:
		return
	match _phase:
		"vyber":
			_start(_words[0])
		"kresleni":
			_end(false)
		"odhaleni":
			_phase = "konec"


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, left = maxf(0.0, _left), twist = twist, painter = _painter,
			guesses = _guesses.slice(-5)}
	if who == PC:
		v.strokes = _visible_strokes()
	else:
		v.role = "malir" if who == _painter else "vestec"
		if who == _painter and _phase == "vyber":
			v.words = _words
	if _phase in ["odhaleni", "konec"]:
		v.success = _success
	if _word != "" and (who == _painter or _phase in ["odhaleni", "konec"]):
		v.word = _word
	return v


func result() -> Dictionary:
	return {success = _success} if _phase == "konec" else {}


func _start(word: String) -> void:
	_word = word
	_phase = "kresleni"
	_left = DRAW_SECONDS


func _end(success: bool) -> void:
	_success = success
	_phase = "odhaleni"
	_left = SHOW_SECONDS


func _guess(text: String) -> void:
	var guess := text.strip_edges().left(MAX_GUESS)
	if guess == "":
		return
	_guesses.append(guess)
	if WordMatch.matches(guess, _word):
		_end(true)


func _paint(data: Dictionary) -> void:
	if data.get("clear") is bool and data.clear:
		if twist != "jeden_tah":
			_strokes.clear()
			_count = 0
		return
	if not data.get("points") is Array:
		return
	if data.get("start") is bool and data.start:
		if twist == "jeden_tah" and not _strokes.is_empty():
			_locked = true
		if not _locked:
			_strokes.append({points = PackedVector2Array(), times = PackedFloat32Array()})
	if _locked or _strokes.is_empty():
		return
	var stroke := _strokes[-1]
	for p: Variant in data.points:
		if _count >= MAX_POINTS:
			return
		if not p is Array or p.size() != 2:
			continue
		var x := number({v = p[0]}, "v", INF)
		var y := number({v = p[1]}, "v", INF)
		if is_inf(x) or is_inf(y):
			continue
		stroke.points.append(Vector2(clampf(x, 0.0, 1.0), clampf(y, 0.0, 1.0)))
		stroke.times.append(_time)
		_count += 1


func _visible_strokes() -> Array:
	var out := []
	for s in _strokes:
		var from := 0
		if twist == "mizejici" and _phase == "kresleni":
			while from < s.times.size() and _time - s.times[from] > INK_SECONDS:
				from += 1
		if from < s.points.size():
			out.append(s.points.slice(from))
	return out
