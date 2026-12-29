class_name Activity
extends Minigame
## Základ aktivity pro jednoho z políčka na mapě. Hraje jen active_player, výsledek je 0 až 3 body.
##
## Pohled: phase "priprava" | "hra" | "vysledek" | "konec", left, points, player a k tomu _scene().

const READY := 1.2
const SHOW_SECONDS := 2.0

var points := 0
var phase := "priprava"
var left := READY


func handle_input(player: int, data: Dictionary) -> void:
	if player == active_player and phase == "hra":
		_play(data)


func tick(delta: float) -> void:
	if phase == "konec":
		return
	left -= delta
	match phase:
		"priprava":
			if left <= 0.0:
				phase = "hra"
				left = _seconds()
		"hra":
			if left <= 0.0:
				finish(_points_at_end())
			else:
				_step(delta)
		"vysledek":
			_after(delta)
			if left <= 0.0:
				phase = "konec"


func view_for(who: int) -> Dictionary:
	var v := {phase = phase, left = maxf(0.0, left), points = points, player = active_player}
	v.merge(_scene(who))
	return v


func result() -> Dictionary:
	return {points = points} if phase == "konec" else {}


func finish(value: int) -> void:
	points = clampi(value, 0, 3)
	phase = "vysledek"
	left = SHOW_SECONDS


## Časový strop samotné hry.
func _seconds() -> float:
	return 10.0


func _play(_data: Dictionary) -> void:
	pass


func _step(_delta: float) -> void:
	pass


## Doběh po konci hry, třeba dojezd výtahu.
func _after(_delta: float) -> void:
	pass


## Kolik bodů má hráč, když vyprší čas.
func _points_at_end() -> int:
	return points


func _scene(_who: int) -> Dictionary:
	return {}
