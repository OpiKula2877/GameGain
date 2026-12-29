extends PhoneGame
## Čtyři šipky a jeden švih na dobu. Telefon vibruje do rytmu a čas doby si měří sám,
## takže nezáleží na tom, jak rychle zpráva dorazí po síti.

const Logic := preload("res://minihry/tanecek/logic.gd")

var _pad: StepPad
var _allowed: Array = []
var _phase := ""
var _beat := -1
## Vteřiny od začátku doby na tomhle telefonu.
var _time := 0.0
var _pulse := 0


func _build() -> void:
	_pad = StepPad.new()
	_pad.swiped.connect(func(way: String, _speed: float) -> void: _step(way))
	add_child(_pad)


func _step(way: String) -> void:
	if _phase != "doba" or _pad.chosen != "" or _time > Logic.BEAT:
		return
	if not _allowed.has(way):
		_pad.refuse(way)
		return
	_pad.chosen = way
	send({move = way, beat = _beat, ms = roundi(_time * 1000.0)})


func _update(view: Dictionary) -> void:
	_pad.color = color()
	_pad.other_color = Ui.PLAYER[1 - me]
	_allowed = view.allowed
	if view.phase == "doba" and (view.beat != _beat or _phase != "doba"):
		_time = view.since
		_pulse = floori(_time / Logic.PULSE)
		_pad.chosen = view.get("mine", "")
		if _beat >= 0:
			TouchControl.buzz(50)
	_phase = view.phase
	_beat = view.beat
	_pad.enabled = _phase != "konec"
	_pad.blocked = _reasons(view)
	var shown: bool = view.has("moves")
	_pad.other = view.moves[1 - me] if shown else ""
	if shown:
		_pad.chosen = view.moves[me]
		_pad.left = 0.0
	_tell(view)


## Křeč je na telefonu jen moje, druhý o ní neví.
func _reasons(view: Dictionary) -> Dictionary:
	var out := {}
	if _phase == "priprava":
		return out
	for spec: Array in [[view.last[me], "last"], [view.cramp, "cramp"], [view.ban, "ban"]]:
		if spec[0] != "":
			out[spec[0]] = spec[1]
	return out


func _tell(view: Dictionary) -> void:
	var sum := "Shody: %d, potřeba %d" % [view.matches, Logic.NEED]
	var fresh := news("done", view.history.size())
	match view.phase:
		"priprava":
			say(str(ceili(view.left)), "Oba stejným směrem. A nemluvit!", Ui.CREAM)
		"konec":
			var good: bool = view.matches >= Logic.NEED
			say("Sehraní!" if good else "Každý jinak", sum, Ui.LEAF if good else Ui.ROSE)
		"ukazka":
			var together: bool = view.history[-1]
			say("Spolu!" if together else "Vedle", sum, Ui.LEAF if together else Ui.ROSE)
			if fresh:
				TouchControl.buzz(200 if together else 40)
		_:
			if _pad.chosen != "":
				say("Drž krok…", sum, color())
			else:
				say("Švihni!", sum)


func _process(delta: float) -> void:
	if _phase != "doba":
		return
	_time += delta
	_pad.left = clampf(1.0 - _time / Logic.BEAT, 0.0, 1.0)
	var pulse := floori(_time / Logic.PULSE)
	if pulse != _pulse:
		_pulse = pulse
		if pulse < 4:
			TouchControl.buzz(14)
